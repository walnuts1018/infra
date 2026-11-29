#!/bin/sh
set -eu

workspace=$1
repository_url=$2
repository_branch=$3

deadline=$(( $(date +%s) + 90 ))
until timeout 3 docker info >/dev/null 2>&1; do
  if [ "$(date +%s)" -ge "$deadline" ]; then
    echo 'Docker daemon did not become ready' >&2
    exit 1
  fi
  sleep 1
done

mkdir -p "$GOMODCACHE" "$GOCACHE" "$CARGO_HOME" "$RUSTUP_HOME" \
  "$MISE_DATA_DIR" "$MISE_CACHE_DIR" "$UV_CACHE_DIR" "$UV_PYTHON_INSTALL_DIR" \
  "$NPM_CONFIG_CACHE" "$PLAYWRIGHT_BROWSERS_PATH" "$PIP_CACHE_DIR" \
  /shared/git /shared/pnpm/store /shared/locks

# イメージ内のstable toolchainを複製せず、追加バージョンだけ共有領域へインストールする。
(
  flock 9
  cd /
  if [ ! -L "$RUSTUP_HOME/toolchains/kandev-system" ]; then
    baked_rustc=$(RUSTUP_HOME=/usr/local/rustup /usr/local/cargo/bin/rustup which rustc)
    rustup toolchain link kandev-system "$(dirname "$(dirname "$baked_rustc")")"
  fi
  if ! rustup show active-toolchain >/dev/null 2>&1; then
    rustup default kandev-system
  fi
) 9>>/shared/locks/rustup.lock

# プロジェクト指定がない場合にもGlobal Virtual Store対応のpnpmを利用する。
(
  flock 9
  cd /
  mise install
  mise reshim
) 9>>/shared/locks/mise-bootstrap.lock

mkdir -p "$workspace"
[ -n "$repository_url" ] || exit 0

normalize_origin() {
  normalized=$(printf '%s\n' "$1" | sed -E \
    -e 's|^(https?://)[^/@]*@|\1|' \
    -e 's|^git@github.com:|https://github.com/|' \
    -e 's|^ssh://git@github.com/|https://github.com/|')
  case "$normalized" in
    https://github.com/*)
      printf '%s\n' "$normalized" | tr '[:upper:]' '[:lower:]' | sed -E 's|/+$||; s|\.git$||; s|$|.git|'
      ;;
    *) printf '%s\n' "$normalized" ;;
  esac
}

origin=$(normalize_origin "$repository_url")
git check-ref-format "refs/heads/$repository_branch"
if git -C "$workspace" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  test "$(git -C "$workspace" rev-parse --show-toplevel)" = "$workspace"
  retained_origin=$(git -C "$workspace" remote get-url origin)
  if [ "$(normalize_origin "$retained_origin")" != "$origin" ]; then
    echo 'Retained workspace repository origin does not match' >&2
    exit 1
  fi
  git -C "$workspace" remote set-url origin "$origin"
  exit 0
fi

if find "$workspace" -mindepth 1 -maxdepth 1 ! -name lost+found -print -quit | grep -q .; then
  echo 'Retained workspace is non-empty but not a valid checkout' >&2
  exit 1
fi

key=$(printf '%s' "$origin" | sha256sum | cut -d ' ' -f 1)
mirror="/shared/git/$key.git"

(
  flock 9
  if [ ! -d "$mirror" ]; then
    temporary=$(mktemp -d /shared/git/.init.XXXXXX)
    trap 'rm -rf "$temporary"' EXIT
    git init --bare --quiet "$temporary"
    # Alternatesを使用する作業環境が古いオブジェクトを参照するため、
    # fetchで参照が移動しても共有オブジェクトを自動削除しない。
    git -C "$temporary" config gc.auto 0
    git -C "$temporary" config gc.pruneExpire never
    git -C "$temporary" config maintenance.auto false
    mv "$temporary" "$mirror"
    trap - EXIT
  fi

  # 認証付きURLを共有リポジトリの設定やFETCH_HEADに保存しない。
  git -C "$mirror" fetch --quiet --no-auto-maintenance --no-write-fetch-head \
    "$repository_url" "+refs/heads/$repository_branch:refs/heads/$repository_branch"

  clone_tmp=$(mktemp -d "$workspace/.clone.XXXXXX")
  trap 'rm -rf "$clone_tmp"' EXIT
  git clone --shared --no-checkout --branch "$repository_branch" -- "$mirror" "$clone_tmp"
  git -C "$clone_tmp" remote set-url origin "$origin"
  git -C "$clone_tmp" reset --hard HEAD
  # 同一Volume内で移動することで、checkout済みファイルの再コピーを防ぐ。
  find "$clone_tmp" -mindepth 1 -maxdepth 1 ! -name .git -exec mv -t "$workspace" -- {} +
  mv "$clone_tmp/.git" "$workspace/.git"
  rmdir "$clone_tmp"
  trap - EXIT
) 9>>"/shared/locks/git-$key.lock"
