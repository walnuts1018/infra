# kurumi

biscuitのバックアップ先を先に構築し、必要なデータのリストアを確認する。既存kurumiを停止・初期化するまでは、新しいberryからkurumi向けのApplicationSetを適用しない。

新しいTalosクラスターではKubernetes APIのBGP VIPとCiliumを利用できることを確認してから、`k8s/bootstrap/spoke/README.md`に従いkurumi Agentを登録する。

infra-privateのリポジトリ認証情報はberryのargocd Namespaceにproject=kurumiのrepository Secretとして登録する。既存の認証情報をGitに保存しない。

```sh
kubectl --context berry apply --server-side -k k8s/_argocd/managed/kurumi
```

旧kurumiのArgo CD root Applicationは新クラスターには適用しない。既存のアプリケーション定義が生成するHelm用の子Applicationはkurumi上のApplication Controllerで管理する。

アプリケーションのストレージ、バックアップからの復元順序、およびAPI VIPの構築手順はTalos移行PRの実装・検証完了後に確定する。
