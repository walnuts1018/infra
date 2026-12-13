# Managed Agent

Talos の Machine Configuration の KubeExternalManifestConfig が、CI で公開された bootstrap manifest をクラスターの初期化時に取得する。Cilium、kubelet CSR approver、Argo CD、Agent は Talos が初回だけ作成する。GitOps の Chart.yaml と Values から snapshot を生成しており、Helm release は作成しない。

構築する PR をマージし、main の CI による snapshot branch の公開が成功してから Talos を bootstrap する。berry の Principal と cert-manager が稼働していることを確認する。管理端末の kubeconfig に biscuit または kurumi context を設定し、次を実行する。

```bash
cluster=biscuit # kurumi の場合は kurumi
kubectl --context "$cluster" wait --for=condition=Ready nodes --all --timeout=600s
mise run agent:certificates "$cluster"
kubectl --context "$cluster" -n argocd rollout status deployment/argocd-agent-agent --timeout=300s
kubectl --context "$cluster" -n argocd wait --for=create "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
kubectl --context "$cluster" -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
```

証明書同期タスクが、初回に限って Redis の認証情報を作成し、公式 argocd-agentctl で Principal に登録する。TLS の秘密鍵や Redis の認証情報は公開 snapshot や Talos Machine Configuration に含めない。以後の更新は Argo CD のみが管理し、証明書更新時は同じ mise タスクを実行する。CA や JWT 鍵の再生成は行わない。

kurumi は初回のみ ServiceMonitor CRD 未導入時の Values を使用する。通常の同期では同じ Chart.yaml と通常の Values を使用する。
