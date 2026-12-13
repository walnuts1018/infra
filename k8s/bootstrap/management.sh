#!/usr/bin/env bash
set -euo pipefail
umask 077
site=${1:?Specify berry, biscuit or kurumi}
case "$site" in
  berry) role=berry; agent=principal ;;
  biscuit|kurumi) role=spoke; agent=agent ;;
  *) exit 2 ;;
esac

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
k() { kubectl --context "$site" -n argocd "$@"; }
hub() { kubectl --context berry -n argocd "$@"; }
apply() { k apply --server-side --field-manager=berry-bootstrap -f -; }
secret() { k create secret generic "$@" --dry-run=client -o json | apply; }
tls() {
  secret "$1" --type=kubernetes.io/tls --from-file="tls.key=$work/$2.key" \
    --from-file="tls.crt=$work/$2.crt" --from-file="ca.crt=$work/${3:-agent}.crt"
}

hub config view --minify -o json | jq -e '.clusters[0].cluster.server == "https://192.168.0.14:6443"' >/dev/null
hub get --raw=/readyz
hub get nodes -o json | jq -e '
  (.items | length) == 1 and .items[0].metadata.name == "cheese" and
  (.items[0].status.nodeInfo.osImage | startswith("NixOS"))' >/dev/null
if [[ $role == spoke ]]; then
  k get --raw=/readyz
  hub rollout status deploy/argocd-agent-principal --timeout=180s
  hub_uid=$(hub get ns kube-system -o jsonpath='{.metadata.uid}')
  site_uid=$(k get ns kube-system -o jsonpath='{.metadata.uid}')
  [[ -n $site_uid && $site_uid != "$hub_uid" ]]
  k get node -o json | jq -e --arg site "$site" '
    all(.items[]; .status.nodeInfo.osImage | startswith("Talos")) and
    ([.items[].metadata.name] | sort == (if $site=="biscuit" then ["eclair"] else ["cake","hotate","lemon","rusk"] end))' >/dev/null
fi

op --account my document get berry-identity --vault k8s-management --out-file "$work/identity.tar"
tar -xf "$work/identity.tar" -C "$work"
openssl verify -CAfile "$work/agent.crt" "$work/$site-redis.crt"
if [[ $role == berry ]]; then
  openssl verify -CAfile "$work/agent.crt" "$work/principal.crt" "$work/resource.crt" "$work/proxy.crt"
  openssl verify -CAfile "$work/ui.crt" "$work/server.crt"
else
  openssl verify -CAfile "$work/agent.crt" "$work/$site-client.crt" "$work/$site-resource.crt"
  hub get secret argocd-agent-ca -o jsonpath='{.data.ca\.crt}' | openssl base64 -A -d | cmp - "$work/agent.crt"
fi
kubectl --context "$site" create ns argocd --dry-run=client -o json |
  jq '.metadata.labels["pod-security.kubernetes.io/enforce"]="baseline"' | apply
current=$(k get secret argocd-agent-ca --ignore-not-found -o jsonpath='{.data.ca\.crt}')
[[ -z $current || $current == "$(openssl base64 -A -in "$work/agent.crt")" ]] || { echo "Unexpected agent CA on $site" >&2; exit 1; }

previous=$(k get secret argocd-redis-tls --ignore-not-found -o jsonpath='{.data.tls\.crt}')
helmfile -f "k8s/bootstrap/$role/helmfile.yaml.gotmpl" --kube-context "$site" template --include-crds > "$work/rendered.yaml"
secret argocd-agent-ca --from-file="ca.crt=$work/agent.crt"
secret argocd-redis --from-file="auth=$work/$site.auth"
tls argocd-redis-tls "$site-redis"
if [[ $role == berry ]]; then
  secret argocd-agent-jwt --from-file="$work/jwt.key"
  tls argocd-server-tls server ui
  tls argocd-agent-principal-tls principal
  tls argocd-agent-resource-proxy-tls resource
  tls argocd-redis-proxy-tls proxy
else
  tls argocd-agent-client-tls "$site-client"
  if [[ $site == kurumi ]]; then
    k create configmap berry-argocd-ca --from-file="ca.crt=$work/ui.crt" --dry-run=client -o json | apply
  fi
fi

k apply --server-side --field-manager=argocd-controller -f "$work/rendered.yaml"
k wait --for=condition=Established crd/applications.argoproj.io crd/applicationsets.argoproj.io crd/appprojects.argoproj.io --timeout=120s
if [[ -n $previous && $previous != "$(openssl base64 -A -in "$work/$site-redis.crt")" ]]; then
  k rollout restart deploy/argocd-redis "deploy/argocd-agent-$agent"
fi
for workload in deploy/argocd-redis deploy/argocd-repo-server "deploy/argocd-agent-$agent" sts/argocd-application-controller; do
  k rollout status "$workload" --timeout=300s
done

if [[ $role == berry ]]; then
  k rollout status deploy/argocd-server --timeout=300s
  k rollout status deploy/argocd-applicationset-controller --timeout=300s
  k apply --server-side --field-manager=argocd-controller -f k8s/_argocd/managed/berry/root.yaml
  k wait --for=create application/berry-argocd application/berry-principal application/berry-resources --timeout=300s
  k wait --for=jsonpath='{.status.sync.status}'=Synced application/berry-argocd application/berry-principal application/berry-resources --timeout=300s
else
  jq -n --rawfile ca "$work/agent.crt" --rawfile cert "$work/$site-resource.crt" --rawfile key "$work/$site-resource.key" \
    '{tlsClientConfig:{caData:($ca|@base64),certData:($cert|@base64),keyData:($key|@base64)}}' > "$work/config"
  hub create secret generic "cluster-$site" --from-literal="name=$site" --from-file="$work/config" \
    --from-literal="server=https://argocd-agent-resource-proxy:9090?agentName=$site" --dry-run=client -o json |
    jq --arg name "$site" '.metadata.labels={"argocd.argoproj.io/secret-type":"cluster","argocd-agent.argoproj-labs.io/agent-name":$name} |
      .metadata.annotations={"argocd.argoproj.io/skip-reconcile":"true","managed-by":"argocd-agent"}' |
    hub apply --server-side --field-manager=berry-bootstrap -f -
  k wait --for=create "application/$site-agent" "application/$site-argocd" --timeout=300s
  k wait --for=jsonpath='{.status.sync.status}'=Synced "application/$site-agent" "application/$site-argocd" --timeout=300s
fi
