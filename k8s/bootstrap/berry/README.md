# berry

cheese上のNixOSとK3sを宣言的に管理する。berryのApplication Controllerは自クラスターの管理基盤とfleet rootだけを同期し、Agent経由のアプリケーションは各クラスターのApplication Controllerが同期する。

## NixOS / K3s

新規構築は公式のaarch64 NixOS SDイメージをUSB SSDに書き込み、Raspberry Pi 4Bのコンソールで初回起動する。管理端末のSSH公開鍵を`/var/lib/berry/authorized_keys/root`にroot所有・0600で配置する。既存DHCP予約の192.168.0.14を利用する。

```sh
git clone https://github.com/walnuts1018/infra /root/infra
cd /root/infra/nix/berry
nixos-rebuild switch --no-update-lock-file --flake .#cheese
```

NixOSの設定とK3sは`nix/berry`で管理する。K3sのパッチバージョンはnixpkgsのflake.lockで決まる。Renovateのlock file maintenanceで更新する。更新はGitの変更を取得して`nixos-rebuild switch --flake .#cheese`を実行する。単一ノードのため無人OS更新は行わない。NixOSのロールバックはK3sのデータストアを巻き戻さないため、K3s更新前はデータストアとserver tokenをクラスター外に暗号化して保存する。

管理用kubeconfigをSSH経由で取得し、serverを`https://192.168.0.14:6443`、context名をberryに設定する。

## Argo CD

Macから実行する。argocd-agentctlはAgentと同じリリースを公式GitHub Releasesから取得する。

```sh
kubectl --context berry create namespace argocd
argocd-agentctl pki init --principal-context berry --principal-namespace argocd
argocd-agentctl pki issue principal --principal-context berry --principal-namespace argocd --ip 192.168.0.14
argocd-agentctl pki issue resource-proxy --principal-context berry --principal-namespace argocd --dns argocd-agent-resource-proxy,argocd-agent-resource-proxy.argocd.svc.cluster.local
argocd-agentctl jwt create-key --principal-context berry --principal-namespace argocd
mise exec -- helmfile -f k8s/bootstrap/berry/helmfile.yaml.gotmpl --kube-context berry sync
kubectl --context berry wait --for=condition=Established crd/applications.argoproj.io --timeout=120s
kubectl --context berry apply --server-side -f k8s/bootstrap/berry/root.yaml
```

PKI初期化は初回のみ実施する。再構築時に既存Agentとの信頼関係を維持する場合はCAとJWT署名鍵を1Passwordから復元し、初期化を繰り返さない。上流ではargocd-agentctl内蔵PKIは開発・テスト用途とされるため、本番運用前に独立したCA発行および証明書更新方式を検証する。CA秘密鍵・JWT署名鍵・K3s server token・復旧用kubeconfigはGitに保存せず、クラスター外の1Passwordにも保存する。kurumiのサービスを復旧に必要としない構成にする。

Principalの接続先は192.168.0.14:30443。ルーターでWANからのアクセスを許可しない。Argo CD UIはClusterIPとし、管理端末から次のコマンドでアクセスする。

```sh
kubectl --context berry -n argocd port-forward svc/argocd-server 8443:443
```

初期パスワードはArgo CDの標準手順で変更する。復旧用のローカル管理者を維持し、通常利用するOIDCを構成しても無効化しない。リポジトリの認証情報は必要なクラスターにのみ登録する。既存のkurumiのArgo CDは移行完了まで変更しない。

通常の更新はberry-rootと子ApplicationがGitから自動同期する。Helmfileは初回構築・障害復旧専用とし、通常運用で同じリソースを二重管理しない。GitOpsから復旧できない場合は同じGit revisionのHelmfileで復旧し、root Applicationの同期を再開する。Agentクラスターのcluster Secretのskip-reconcile注釈と、Application/AppProject/Repository Secretのargocd-agent=trueラベルを確認する。
