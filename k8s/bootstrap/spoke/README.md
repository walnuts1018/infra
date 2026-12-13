# Managed Agent

初回のみ、CNI が起動した Talos クラスターの kubeconfig context を指定して実行する。berry が稼働し、cert-manager の Certificate が Ready であることを確認する。

```bash
set -euo pipefail
cluster=biscuit # kurumi の場合は kurumi
charts=$(mktemp -d)
trap 'rm -rf -- "$charts"' EXIT
mcl fetch --all --locked --project-dir k8s --variant "$cluster" --jobs 2
k() { kubectl --context "$cluster" "$@"; }
k get nodes -o wide
k create namespace argocd
k label namespace argocd pod-security.kubernetes.io/enforce=baseline
openssl rand -hex 32 | tr -d '\n' | k -n argocd create secret generic argocd-redis --from-file=auth=/dev/stdin
mise run agent:certificates "$cluster"
mcl export chart k8s/bootstrap/charts/argocd --output-dir "$charts/argocd"
helm template argocd "$charts/argocd" --namespace argocd --include-crds -f k8s/bootstrap/charts/argocd/spoke.yaml | k apply --server-side --field-manager=argocd-controller -f -
k wait --for=condition=Established crd/applications.argoproj.io crd/applicationsets.argoproj.io crd/appprojects.argoproj.io --timeout=120s
mcl export chart k8s/bootstrap/charts/agent --output-dir "$charts/agent"
helm template argocd-agent-agent "$charts/agent" --namespace argocd --include-crds | k apply --server-side --field-manager=argocd-controller -f -
argocd-agentctl agent create "$cluster" --principal-context berry --principal-namespace argocd --tls-from-secret "$cluster-resource-tls" --ca-from-secret argocd-agent-ca
k -n argocd rollout status deploy/argocd-agent-agent --timeout=300s
k -n argocd wait --for=create "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
k -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
```

Helm release を作らず、以後の更新は berry の ApplicationSet から管理する。初回の証明書投入に使用する `agent:certificates` は定期的な証明書配布にも使用する。毎月実行し、cert-manager の発行済みリーフと Resource Proxy 用 cluster Secret を同期する。CA や JWT 鍵の再生成は行わない。

`cluster-<name>` Secret は Resource Proxy を参照し、`argocd.argoproj.io/skip-reconcile: "true"` を持つ。Spoke で実行する Application は argocd Namespace に置き、`argocd-agent: "true"` ラベルを付け、spec.project と spec.destination.name を同じクラスター名にする。
