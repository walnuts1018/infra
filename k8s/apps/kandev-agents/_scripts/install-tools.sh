#!/bin/sh
set -eu

group=$1
version=$2
shift 2
case "$version" in
  ''|*[!a-zA-Z0-9._+-]*) exit 1 ;;
esac

mkdir -p /tools/bin /tools/cli-plugins

for source in "$@"; do
  name=$(basename "$source")
  # 同じバージョンのイメージでもバイナリが変わる場合があるため、内容ごとに不変のパスへ配置する。
  digest=$(sha256sum "$source")
  destination="/shared/tools/$group/$version/${digest%% *}"
  mkdir -p "$destination"
  target="$destination/$name"
  if [ ! -x "$target" ]; then
    temporary=$(mktemp "$destination/.${name}.XXXXXX")
    trap 'rm -f "$temporary"' EXIT
    cp "$source" "$temporary"
    chmod 755 "$temporary"
    # 複数Podが同時に初期化されても、書き込み途中のバイナリを公開しない。
    ln "$temporary" "$target" 2>/dev/null || test -x "$target"
    rm -f "$temporary"
    trap - EXIT
  fi
  case "$name" in
    docker-*) ln -sf "$target" "/tools/cli-plugins/$name" ;;
    *) ln -sf "$target" "/tools/bin/$name" ;;
  esac
done
