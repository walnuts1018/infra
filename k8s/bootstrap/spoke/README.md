# Managed Agent

Talos クラスターで Cilium と CSR Approver を適用した後、berry の Principal と cert-manager が起動していることを確認する。

```bash
set -euo pipefail
cluster=biscuit # kurumi の場合は kurumi
k() { kubectl --context "$cluster" "$@"; }
mcl fetch --locked k8s/bootstrap
k create namespace argocd --dry-run=client -o yaml | k apply --server-side -f -
k label namespace argocd pod-security.kubernetes.io/enforce=baseline --overwrite
mise run agent:certificates "$cluster"
mcl render k8s/bootstrap/argocd/spoke/main.mcl | k -n argocd apply --server-side --field-manager=argocd-controller -f -
k wait --for=condition=Established crd/applications.argoproj.io crd/applicationsets.argoproj.io crd/appprojects.argoproj.io --timeout=120s
mcl render k8s/bootstrap/agent/main.mcl | k -n argocd apply --server-side --field-manager=argocd-controller -f -
k -n argocd rollout status deployment/argocd-agent-agent --timeout=300s
k -n argocd wait --for=create "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
k -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
```

以後は berry の ApplicationSet が同じ MCL エントリーポイントを同期する。証明書の定期更新は `mise run agent:certificates "$cluster"` を使用する。

## kurumi の CNI 初回適用

Agent を適用する前に、Prometheus Operator の CRD と Cilium を適用する。Cilium の監視設定は通常の GitOps と共通とする。

```bash
set -euo pipefail
mcl fetch --locked k8s/apps/prometheus-operator-crds/main.mcl
mcl fetch --locked k8s/bootstrap
kubectl --context kurumi apply --server-side -f k8s/bootstrap/talos/namespaces.yaml
mcl render --phase bootstrap k8s/apps/prometheus-operator-crds/main.mcl | kubectl --context kurumi apply --server-side --field-manager=argocd-controller -f -
kubectl --context kurumi wait --for=condition=Established crd/servicemonitors.monitoring.coreos.com crd/podmonitors.monitoring.coreos.com --timeout=120s
mcl render k8s/bootstrap/cilium/kurumi/main.mcl | kubectl --context kurumi -n cilium-system apply --server-side --field-manager=argocd-controller -f -
mcl render k8s/bootstrap/csr-approver/kurumi/main.mcl | kubectl --context kurumi -n kube-system apply --server-side --field-manager=argocd-controller -f -
kubectl --context kurumi -n cilium-system rollout status daemonset/cilium --timeout=600s
kubectl --context kurumi wait --for=condition=Ready nodes --all --timeout=600s
```

その後、上記の Agent の初回構築手順を `cluster=kurumi` で実行する。
