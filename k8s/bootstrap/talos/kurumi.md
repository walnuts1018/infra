# kurumi

biscuitのバックアップ先を先に構築し、必要なデータのリストアを確認する。既存kurumiを停止・初期化するまでは、新しいberryからkurumi向けのApplicationSetを適用しない。

1PasswordのTerraform Runner vaultにterraform-talos-kurumiを作り、state_passphraseを設定する。BGP VIPとルーターの設定を事前に確認した上で、以下を実行する。

```sh
mise run talos:images kurumi
```

表示されたISOから全ノードをMaintenance Modeで起動し、対象ディスクを確認する。

```sh
mise run talos:apply kurumi
```

管理用talosconfigとkubeconfigを取得してcontext名をkurumiに設定する。新しいKubernetes APIのVIP経由で接続できることを確認した後、以下を実行する。

```sh
mise run talos:bootstrap kurumi
```

以後Argo CD、Agent、CiliumはberryのGitOps管理とする。

infra-privateのリポジトリ認証情報はberryのargocd Namespaceにproject=kurumiのrepository Secretとして登録する。既存の認証情報をGitに保存しない。

```sh
kubectl --context berry -n argocd get applications
```

旧kurumiのArgo CD root Applicationは新クラスターには適用しない。既存のアプリケーション定義が生成するHelm用の子Applicationはkurumi上のApplication Controllerで管理する。

アプリケーションのストレージ、バックアップからの復元順序、およびAPI VIPの構築手順はTalos移行PRの実装・検証完了後に確定する。
