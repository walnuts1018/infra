# Managed Agent

Talos クラスターで Cilium と CSR Approver を適用した後、berry の Principal と cert-manager が起動していることを確認する。

```bash
set -euo pipefail
cluster=biscuit
k() { kubectl --context "$cluster" "$@"; }
mise run fetch:bootstrap
k create namespace argocd
k label namespace argocd pod-security.kubernetes.io/enforce=baseline
mise run agent:certificates "$cluster"
mcl render --phase bootstrap k8s/bootstrap/argocd/spoke/main.mcl | k apply --server-side --field-manager=argocd-controller -f -
k wait --for=condition=Established crd/applications.argoproj.io crd/applicationsets.argoproj.io crd/appprojects.argoproj.io --timeout=120s
mcl render k8s/bootstrap/argocd/spoke/main.mcl | k -n argocd apply --server-side --field-manager=argocd-controller -f -
mcl render k8s/bootstrap/agent/main.mcl | k -n argocd apply --server-side --field-manager=argocd-controller -f -
k -n argocd rollout status deployment/argocd-agent-agent --timeout=300s
k -n argocd wait --for=create "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
k -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
```

以後は berry の ApplicationSet が同じ MCL エントリーポイントを同期する。証明書の定期更新は `mise run agent:certificates "$cluster"` を使用する。
