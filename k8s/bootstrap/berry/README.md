# berry

cheese上のK3sを管理専用クラスターとして使用する。Argo CD Application Controllerはbiscuit/kurumiに配置するため、berry自身のK3sとHelmリリースは手動で宣言的に適用する。

## K3s

`k3s/berry/config.yaml`は新規構築時の構成。既存のK3s(v1.35.4+k3s1)に適用する場合は先にサービスの起動引数、既存config.yaml、データストア、Traefik/ServiceLB/metrics-serverの依存関係を確認する。既存設定を上書きする前にK3sデータストアとserver tokenを暗号化してクラスター外へ退避する。Secrets Encryptionを有効にする際は既存Secretの再暗号化状況を確認する。

新規構築時はK3sの公式インストーラーでバージョンを指定し、config.yamlを`/etc/rancher/k3s/config.yaml`に配置する。kubeconfigのcontext名はberryとする。

## Argo CD

Macから実行する。argocd-agentctlはAgentと同じリリースを公式GitHub Releasesから取得する。

```sh
kubectl --context berry create namespace argocd
argocd-agentctl pki init --principal-context berry --principal-namespace argocd
argocd-agentctl pki issue principal --principal-context berry --principal-namespace argocd --ip 192.168.0.14
argocd-agentctl pki issue resource-proxy --principal-context berry --principal-namespace argocd --dns argocd-agent-resource-proxy,argocd-agent-resource-proxy.argocd.svc.cluster.local
argocd-agentctl jwt create-key --principal-context berry --principal-namespace argocd
mise exec -- helmfile -f k8s/bootstrap/berry/helmfile.yaml sync
kubectl --context berry apply --server-side -k k8s/bootstrap/berry/resources
```

PKI初期化は初回のみ実施し、既存のCAとJWT署名鍵を再生成しない。CA秘密鍵・JWT署名鍵・K3s server token・復旧用kubeconfigはGitに保存せず、クラスター外の1Passwordにも保存する。kurumiのサービスを復旧に必要としない構成にする。

Principalの接続先は192.168.0.14:30443。ルーターでWANからのアクセスを許可しない。Argo CD UIはClusterIPとし、管理端末から次のコマンドでアクセスする。

```sh
kubectl --context berry -n argocd port-forward svc/argocd-server 8443:443
```

初期パスワードはArgo CDの標準手順で変更する。リポジトリの認証情報は必要なクラスターにのみ登録する。既存のkurumiのArgo CDは移行完了まで変更しない。

更新時は`helmfile sync`と`kubectl apply --server-side -k`を再実行する。helmfileとKustomize以外の独自デプロイコントローラーは導入しない。
