# biscuit

Talosの初期構築後、Macからbiscuitのkubeconfigを取得し、context名をbiscuitに設定する。

```sh
helm upgrade --install cilium cilium --repo https://helm.cilium.io/ --version 1.20.5 --namespace cilium-system --create-namespace --kube-context biscuit -f k8s/bootstrap/talos/cilium-values.yaml -f k8s/bootstrap/talos/biscuit-cilium-values.yaml
kubectl --context biscuit -n cilium-system rollout status daemonset/cilium
```

berryを先に構築して、`k8s/bootstrap/spoke/README.md`に沿ってbiscuit Agentを登録する。Ciliumは以後berryのApplicationで管理し、Helm CLIからの重複更新はしない。

SeaweedFSの起動前に1Passwordから独立したS3アクセスキーとTLS証明書を取得し、biscuitのseaweedfs NamespaceにSecretを登録する。TLS証明書にはバックアップ用の接続先IP 192.168.16.10または使用するDNS名が必要。S3設定には匿名ユーザーを含めず、バックアップ用途別にbucket-scoped identityを作成する。

```sh
kubectl --context biscuit create namespace seaweedfs
kubectl --context biscuit -n seaweedfs create secret generic seaweedfs-s3-config --from-file=config.json=/dev/stdin < /secure/path/s3-config.json
kubectl --context biscuit -n seaweedfs create secret tls seaweedfs-tls --cert=/secure/path/tls.crt --key=/secure/path/tls.key
kubectl --context berry apply --server-side -k k8s/_argocd/managed/biscuit
```

SeaweedFSの接続先はhttps://192.168.16.10。VyOSの既存192.168.16.0/24のBGP許可範囲を利用する。WANには公開しない。バックアップクライアントは発行CAを信頼するように構成する。

バックアップ先を切り替えた後は、Longhorn、Velero、DB、S3データについて実際にバックアップとリストアを検証する。容量不足または復元失敗があればkurumiを初期化しない。
