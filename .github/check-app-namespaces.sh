#!/usr/bin/env bash
set -euo pipefail

apps=$(jq -cn '[inputs | . as $app | $app.clusters | keys[] | {cluster: ., namespace: $app.namespace, path: input_filename}]' k8s/apps/*/app.json)
if ! mcl check k8s/policies/app-namespaces.mcl --parameter "apps=$apps"; then
  while IFS= read -r app; do
    if ! mcl check k8s/policies/app-namespaces.mcl --parameter "apps=[$app]" >/dev/null 2>&1; then
      jq -r '"\(.path): namespace \(.namespace) is not declared for cluster \(.cluster)"' <<< "$app" >&2
    fi
  done < <(jq -c '.[]' <<< "$apps")
  exit 1
fi
