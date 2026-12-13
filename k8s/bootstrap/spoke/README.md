# Managed Agent

biscuit/kurumiのArgo CD Application Controller、Repo Server、Redis、Agentを管理する。CNIが動作し、berryのPrincipalが起動した状態で実行する。ここでは例としてbiscuitを登録する。kurumiの場合はcontextとAgent名をkurumiに置き換える。

```sh
kubectl --context biscuit create namespace argocd
argocd-agentctl agent create biscuit --principal-context berry --principal-namespace argocd --resource-proxy-server argocd-agent-resource-proxy:9090
argocd-agentctl pki issue agent biscuit --principal-context berry --agent-context biscuit --agent-namespace argocd
mise exec -- helmfile -f k8s/bootstrap/spoke/helmfile.yaml --kube-context biscuit sync
argocd-agentctl agent list --principal-context berry
```

Agentごとに独立したクライアント証明書を発行する。登録済みAgentに対して`agent create`を再実行する必要はない。証明書の更新は`pki issue agent --upsert`を使用し、Agentの再接続を確認する。

ApplicationSetとAppProjectはberryのKubernetes APIに適用する。各Agent上の既存のHelmリリースを同じArgo CD Applicationで重複管理しない。
