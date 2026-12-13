# biscuit

berryを先に構築する。既存のAWS SSOプロファイルwalnuts1018を使用し、1PasswordのTerraform Runner vaultにterraform-talos-biscuitという項目を作り、state_passphraseを設定する。

```sh
mise run talos:images biscuit
```

表示されたISOからeclairをMaintenance Modeで起動し、ディスクの識別子を確認する。既存のディスクを初期化する前に、対象ノードとディスクを再確認する。

```sh
mise run talos:apply biscuit
```

Talosの標準CLIで管理用talosconfigとkubeconfigを取得し、Kubernetes context名をbiscuitに設定する。次のタスクがCilium、Agent登録、証明書、Argo CDの初期構築を実施する。

```sh
mise run talos:bootstrap biscuit
```

以後Cilium、Argo CD、Agentはberry-rootから自動同期する。Helmfileによる初期構築タスクは通常の更新には使用しない。

SeaweedFSの起動前に1Passwordから独立したS3アクセスキーとTLS証明書を取得し、biscuitのseaweedfs NamespaceにSecretを登録する。TLS証明書にはバックアップ用の接続先IP 192.168.16.10または使用するDNS名が必要。S3設定には匿名ユーザーを含めず、バックアップ用途別にbucket-scoped identityを作成する。

```sh
kubectl --context biscuit create namespace seaweedfs
kubectl --context biscuit -n seaweedfs create secret generic seaweedfs-s3-config --from-file=config.json=/dev/stdin < /secure/path/s3-config.json
kubectl --context biscuit -n seaweedfs create secret tls seaweedfs-tls --cert=/secure/path/tls.crt --key=/secure/path/tls.key
kubectl --context berry -n argocd get applications
```

SeaweedFSの接続先はhttps://192.168.16.10。VyOSの既存192.168.16.0/24のBGP許可範囲を利用する。WANには公開しない。バックアップクライアントは発行CAを信頼するように構成する。

バックアップ先を切り替えた後は、Longhorn、Velero、DB、S3データについて実際にバックアップとリストアを検証する。容量不足または復元失敗があればkurumiを初期化しない。
