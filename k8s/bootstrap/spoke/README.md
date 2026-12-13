# Managed Agent

初回のみ、対象の Talos クラスターの kubeconfig context を指定して実行する。berry が稼働し、cert-manager の Certificate が Ready であることを確認する。管理端末で `mise install helm kubectl jq github:argoproj-labs/argocd-agent` を実行しておく。

```bash
set -euo pipefail
cluster=biscuit # kurumi の場合は kurumi
k() { kubectl --context "$cluster" "$@"; }
k get nodes -o json | jq -e --arg site "$cluster" 'all(.items[]; .status.nodeInfo.osImage|startswith("Talos")) and ([.items[].metadata.name]|sort == (if $site=="biscuit" then ["eclair"] else ["cake","hotate","lemon","rusk"] end))' >/dev/null
for ns in cilium-system cilium-secrets; do
  k create namespace "$ns" --dry-run=client -o yaml | k apply --server-side -f -
done
k label namespace cilium-system pod-security.kubernetes.io/enforce=privileged --overwrite
values=(-f "k8s/bootstrap/charts/cilium/$cluster.yaml")
if [ "$cluster" = kurumi ]; then
  values+=(-f k8s/bootstrap/charts/cilium/kurumi-bootstrap.yaml)
fi
helm dependency build k8s/bootstrap/charts/cilium
helm template cilium k8s/bootstrap/charts/cilium --namespace cilium-system --include-crds "${values[@]}" | k apply --server-side --field-manager=argocd-controller -f -
k -n cilium-system rollout status daemonset/cilium --timeout=600s
k wait --for=condition=Ready nodes --all --timeout=600s
helm dependency build k8s/bootstrap/charts/csr-approver
helm template kubelet-csr-approver k8s/bootstrap/charts/csr-approver --namespace kube-system --include-crds -f "k8s/bootstrap/charts/csr-approver/$cluster.yaml" | k apply --server-side --field-manager=argocd-controller -f -
k -n kube-system rollout status deployment/kubelet-csr-approver --timeout=300s
```

kurumi の初回だけ、ServiceMonitor CRD がまだ存在しないため監視機能の Values を一時的に変更する。通常の同期では同じ Chart.yaml と通常の Values を使用する。

続けて以下を実行する。

```bash
k create namespace argocd
k label namespace argocd pod-security.kubernetes.io/enforce=baseline
openssl rand -hex 32 | tr -d '\n' | k -n argocd create secret generic argocd-redis --from-file=auth=/dev/stdin
mise run agent:certificates "$cluster"
helm dependency build k8s/bootstrap/charts/argocd
helm template argocd k8s/bootstrap/charts/argocd --namespace argocd --include-crds -f k8s/bootstrap/charts/argocd/spoke.yaml | k apply --server-side --field-manager=argocd-controller -f -
k wait --for=condition=Established crd/applications.argoproj.io crd/applicationsets.argoproj.io crd/appprojects.argoproj.io --timeout=120s
helm dependency build k8s/bootstrap/charts/agent
helm template argocd-agent-agent k8s/bootstrap/charts/agent --namespace argocd --include-crds | k apply --server-side --field-manager=argocd-controller -f -
argocd-agentctl agent create "$cluster" --principal-context berry --principal-namespace argocd --tls-from-secret "$cluster-resource-tls" --ca-from-secret argocd-agent-ca
k -n argocd rollout status deploy/argocd-agent-agent --timeout=300s
k -n argocd wait --for=create "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
k -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
```

Helm release を作らず、以後の更新は berry の ApplicationSet から管理する。初回の証明書投入に使用する `agent:certificates` は定期的な証明書配布にも使用する。毎月実行し、cert-manager の発行済みリーフと Resource Proxy 用 cluster Secret を同期する。CA や JWT 鍵の再生成は行わない。

`cluster-<name>` Secret は Resource Proxy を参照し、`argocd.argoproj.io/skip-reconcile: "true"` を持つ。Spoke で実行する Application は argocd Namespace に置き、`argocd-agent: "true"` ラベルを付け、spec.project と spec.destination.name を同じクラスター名にする。
