# berry

cheese上のK3sを管理専用クラスターとして使用する。Argo CD Application Controllerはbiscuit/kurumiに配置するため、berry自身のK3sとHelmリリースは手動で宣言的に適用する。

## K3s

berryは既存データを引き継がずに再構築する。cheeseを64-bit Raspberry Pi OSで起動し、既存のDHCP予約で192.168.0.14が割り当てられることを確認する。OSのSSH鍵、管理ユーザー、ネットワーク設定を復旧し、Macから以下を実行する。

```sh
ssh cheese 'sudo install -d -m 0755 /etc/rancher/k3s'
ssh cheese 'sudo tee /etc/rancher/k3s/config.yaml >/dev/null' < k3s/berry/config.yaml
ssh cheese 'curl -fsSL https://get.k3s.io -o /tmp/k3s-install.sh'
ssh cheese "sudo env $(cat k3s/berry/install.env) sh /tmp/k3s-install.sh"
ssh cheese 'rm -f /tmp/k3s-install.sh'
```

K3sのインストールバージョンは`k3s/berry/install.env`で管理する。K3sの管理用kubeconfigはSSH経由で安全に取得し、serverを`https://192.168.0.14:6443`、context名をberryに設定する。K3sのserver tokenとデータストアは復旧用に暗号化してクラスター外に保存する。

## Argo CD

Macから実行する。argocd-agentctlはAgentと同じリリースを公式GitHub Releasesから取得する。

```sh
kubectl --context berry create namespace argocd
argocd-agentctl pki init --principal-context berry --principal-namespace argocd
argocd-agentctl pki issue principal --principal-context berry --principal-namespace argocd --ip 192.168.0.14
argocd-agentctl pki issue resource-proxy --principal-context berry --principal-namespace argocd --dns argocd-agent-resource-proxy,argocd-agent-resource-proxy.argocd.svc.cluster.local
argocd-agentctl jwt create-key --principal-context berry --principal-namespace argocd
mise exec -- helmfile -f k8s/bootstrap/berry/helmfile.yaml --kube-context berry sync
kubectl --context berry apply --server-side -k k8s/bootstrap/berry/resources
```

PKI初期化は初回のみ実施する。再構築時に既存Agentとの信頼関係を維持する場合はCAとJWT署名鍵を1Passwordから復元し、初期化を繰り返さない。上流ではargocd-agentctl内蔵PKIは開発・テスト用途とされるため、本番運用前に独立したCA発行および証明書更新方式を検証する。CA秘密鍵・JWT署名鍵・K3s server token・復旧用kubeconfigはGitに保存せず、クラスター外の1Passwordにも保存する。kurumiのサービスを復旧に必要としない構成にする。

Principalの接続先は192.168.0.14:30443。ルーターでWANからのアクセスを許可しない。Argo CD UIはClusterIPとし、管理端末から次のコマンドでアクセスする。

```sh
kubectl --context berry -n argocd port-forward svc/argocd-server 8443:443
```

初期パスワードはArgo CDの標準手順で変更する。リポジトリの認証情報は必要なクラスターにのみ登録する。既存のkurumiのArgo CDは移行完了まで変更しない。

更新時は`helmfile --kube-context berry sync`と`kubectl apply --server-side -k`を再実行する。helmfileとKustomize以外の独自デプロイコントローラーは導入しない。
