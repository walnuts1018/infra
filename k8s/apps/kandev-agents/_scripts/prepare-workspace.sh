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
  /shared/git /shared/pnpm/store /shared/locks "$GOBIN" "$CARGO_INSTALL_ROOT" \
  "$UV_TOOL_DIR" "$UV_TOOL_BIN_DIR" "$NPM_CONFIG_PREFIX"

if [ ! -e "$CARGO_HOME/config.toml" ] && [ ! -e "$CARGO_HOME/config" ]; then
  cat > "$CARGO_HOME/config.toml" <<'EOF'
[source.crates-io]
replace-with = "kandev-crates"
[source.kandev-crates]
registry = "sparse+http://kellnr.kandev-cache.svc.cluster.local:8000/api/v1/cratesio/"
EOF
fi

# イメージ内のツールチェーンは既に利用できるため、タスク固有のrustup設定から参照する。
(
  cd /
  if [ ! -L "$RUSTUP_HOME/toolchains/kandev-system" ]; then
    baked_rustc=$(RUSTUP_HOME=/usr/local/rustup /usr/local/cargo/bin/rustup which rustc)
    rustup toolchain link kandev-system "$(dirname "$(dirname "$baked_rustc")")"
  fi
  if ! rustup show active-toolchain >/dev/null 2>&1; then
    rustup default kandev-system
  fi
)

# プロジェクト指定がない場合にもpnpmを利用できるようにする。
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
  if [ -f "$workspace/.git/kandev-initializing" ]; then
    if [ -f "$workspace/.kandev-clone/.initializing" ]; then
      rm -rf "$workspace/.kandev-clone"
    fi
    git -C "$workspace" reset --hard HEAD
    rm "$workspace/.git/kandev-initializing"
  fi
  exit 0
fi

# 初期化中にPodが停止しても、利用者が作成したファイルは削除しない。
clone_tmp="$workspace/.kandev-clone"
if [ -d "$clone_tmp" ]; then
  if [ -f "$clone_tmp/.initializing" ]; then
    rm -rf "$clone_tmp"
  else
    rmdir "$clone_tmp"
  fi
fi
if find "$workspace" -mindepth 1 -maxdepth 1 ! -name lost+found -print -quit | grep -q .; then
  echo 'Retained workspace is non-empty but not a valid checkout' >&2
  exit 1
fi

key=$(printf '%s' "$origin" | sha256sum | cut -d ' ' -f 1)
mirror="/shared/git/$key.git"

mkdir "$clone_tmp"
touch "$clone_tmp/.initializing"
trap 'rm -rf "$clone_tmp"' EXIT
(
  flock 9
  git init --bare --quiet "$mirror"
  git -C "$mirror" config gc.autoDetach false

  # 共有リポジトリの参照を更新し、上流で削除された参照も削除する。
  git -C "$mirror" fetch --quiet --prune --no-write-fetch-head \
    "$repository_url" '+refs/heads/*:refs/heads/*' '+refs/tags/*:refs/tags/*'

  # 上流の参照からcloneし、共有オブジェクトへの永続的な依存を残さない。
  git clone --no-checkout --reference "$mirror" --dissociate \
    --branch "$repository_branch" -- "$repository_url" "$clone_tmp/repository"
) 9>>"/shared/locks/git-$key.lock"

git -C "$clone_tmp/repository" remote set-url origin "$origin"
touch "$clone_tmp/repository/.git/kandev-initializing"
mv "$clone_tmp/repository/.git" "$workspace/.git"
rm -rf "$clone_tmp"
trap - EXIT
git -C "$workspace" reset --hard HEAD
rm "$workspace/.git/kandev-initializing"
