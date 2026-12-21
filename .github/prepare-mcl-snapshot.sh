#!/usr/bin/env bash
set -euo pipefail

source_dir=${1:?}
output_dir=${2:?}
count=0

while IFS= read -r -d '' source; do
  path=${source#"$source_dir"/}
  destination="$output_dir/$path"
  mkdir -p "$(dirname "$destination")"
  yq '
    select(.kind != "Secret") |
    del(
      (.. | select(tag == "!!map" and .kind == "Secret") | .data),
      (.. | select(tag == "!!map" and .kind == "Secret") | .stringData)
    )
  ' "$source" > "$destination"
  if [[ -s "$destination" ]]; then
    count=$((count + 1))
  else
    rm "$destination"
  fi
done < <(find "$source_dir" -type f \( -name '*.yaml' -o -name '*.yml' \) -print0)

printf 'Prepared %s YAML files for publication\n' "$count"
(( count > 0 ))
