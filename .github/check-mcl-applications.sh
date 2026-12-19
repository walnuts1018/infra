#!/usr/bin/env bash
# Only the ApplicationSet controller runs, never the Application controller or live credentials.
set -euo pipefail
work=$(mktemp -d "${RUNNER_TEMP:?}/mcl.XXXXXXXX")
export KUBECONFIG="$work/kubeconfig"
berry=k8s/snapshots/berry/clusters/berry

# Use the real source path, destination and parameter encoding, including the plugin's
# lifecycle and namespace handling. Reuse the verified, locked fetch without networking.
generate() {
  local app=$1 path
  jq -e '.spec.source | .plugin.name == "mcl" and .helm == null and .targetRevision == "main"' <<< "$app" >/dev/null
  path=$(jq -er '.spec.source.path' <<< "$app")
  docker run --rm --network none --read-only --cap-drop ALL --tmpfs /tmp \
    --user "$(id -u):$(id -g)" -v "$PWD/k8s:/repo/k8s:ro" -w "/repo/$path" \
    -e MCL_CACHE_DIRECTORY=/repo/k8s/.mcl/cache -e GOMAXPROCS=2 \
    -e ARGOCD_APP_SOURCE_PATH="$path" -e ARGOCD_APP_NAME="$(jq -r '.metadata.name' <<< "$app")" \
    -e ARGOCD_APP_NAMESPACE="$(jq -r '.spec.destination.namespace // ""' <<< "$app")" \
    -e ARGOCD_APP_PARAMETERS="$(jq -c '.spec.source.plugin.parameters' <<< "$app")" \
    --entrypoint /usr/local/bin/mcl-argocd "${MCL_IMAGE:?}" generate
}

generate "$(yq -o=json '.' k8s/bootstrap/berry/root.yaml)" > "$work/root.yaml"
yq -o=json -I=0 '.' "$work/root.yaml" > "$work/root.json"

# argocd appset generate rejects templated projects. Exercise the real controller on
# a disposable API instead. No repo-server: replace only the Git file lookup with
# this checkout's matching app.json files, preserving the actual matrix/list and patches.
jq -r 'select(.kind == "ApplicationSet" and .metadata.name == "apps") |
  .spec.generators[].matrix.generators[].git.files[]? |
  (if .exclude then ":(glob,exclude)" else ":(glob)" end) + .path' "$work/root.json" > "$work/patterns"
echo '[]' > "$work/inventory"
if [[ -s $work/patterns ]]; then
  mapfile -t patterns < "$work/patterns"
  git ls-files -- "${patterns[@]}" > "$work/files"
  mapfile -t files < "$work/files"
  (( ${#files[@]} > 0 ))
  jq -n '[inputs | . + {path: (input_filename | split("/") | {path: (.[:-1] | join("/")), basename: .[-2]})}]' \
    "${files[@]}" > "$work/inventory"
fi

kind create cluster --name mcl --kubeconfig "$KUBECONFIG" --wait 2m
trap 'kind delete cluster --name mcl' EXIT
kubectl create namespace argocd
kubectl config set-context --current --namespace=argocd
argocd="$berry/argocd/main.yaml"
yq 'select(.kind == "CustomResourceDefinition")' "$argocd" | kubectl apply --server-side -f -
# kubectl wait can fail immediately when the API returns conditions: null.
wait_ready() {
  local condition=$1 status
  shift
  for _ in {1..60}; do
    status=$(kubectl get "$@" -o json | jq '[.items[] | {name:.metadata.name, conditions:(.status.conditions // [])}]')
    if jq -e --arg type "$condition" 'length > 0 and all(.[]; any(.conditions[]; .type == $type and .status == "True"))' \
      <<< "$status" >/dev/null; then return 0; fi
    sleep 2
  done
  echo "$status" >&2
  return 1
}
wait_ready Established crd/applications.argoproj.io crd/applicationsets.argoproj.io crd/appprojects.argoproj.io
echo '{"apiVersion":"argoproj.io/v1alpha1","kind":"AppProject","metadata":{"name":"default"},"spec":{}}' | kubectl create -f -
for site in biscuit kurumi; do
  [[ -d k8s/clusters/$site ]] || continue
  site="$site" yq 'select(.kind == "AppProject" and .metadata.name == strenv(site))' "$berry/resources/main.yaml" | kubectl create -f -
  kubectl create secret generic "$site" --from-literal=name="$site" --from-literal=server="https://$site.invalid"
  kubectl label secret "$site" argocd.argoproj.io/secret-type=cluster argocd-agent.argoproj-labs.io/agent-name="$site"
done
yq 'select(.kind == "ConfigMap" or .metadata.name == "argocd-secret" or .metadata.name == "argocd-applicationset-controller")' \
  "$argocd" | kubectl apply --server-side -f -
kubectl rollout status deployment/argocd-applicationset-controller --timeout=3m
jq -s --slurpfile inventory "$work/inventory" '
  {apiVersion:"v1",kind:"List",items:[.[] | select(.kind == "ApplicationSet") |
    (.spec.generators[] | select(.matrix).matrix.generators[] | select(.git)) = {list:{elements:$inventory[0]}}]}' \
  "$work/root.json" | kubectl apply --server-side -f -
wait_ready ResourcesUpToDate applicationsets
kubectl get applications -o json | jq -c '.items[]' > "$work/generated.json"
jq -c 'select(.kind == "Application")' "$work/root.json" >> "$work/generated.json"
for name in "$@"; do
  echo "Checking $name"
  app=$(jq -ces --arg name "$name" 'map(select(.metadata.name == $name)) | select(length == 1) | .[0]' "$work/generated.json")
  generate "$app" > "$work/$name.yaml"
  test -s "$work/$name.yaml"
done
# SSO is deliberately absent until the final management cutover.
expected=$(yq -r '."argo-cd".configs.cm."oidc.config" // ""' k8s/bootstrap/charts/argocd/sso.yaml)
actual=$(yq -r 'select(.kind == "ConfigMap" and .metadata.name == "argocd-cm") | .data."oidc.config" // ""' "$work/berry-argocd.yaml")
[[ "$actual" == "$expected" ]]
