# Kubernetes

- `bootstrap/`: berry の独立管理プレーンと Talos・Argo CD Agent の初期構築
- `_argocd/managed/`: berry が管理するアプリケーションと各クラスタへの配置
- `managed/biscuit/`: 独立バックアップ基盤の MCL エントリーポイント
- `apps/<name>/app.json`: アプリケーションの配置メタデータ
- `apps/<name>/main.mcl`: ネイティブ MCL のマニフェスト
- `components/`: 共通 MCL モジュールと入力
- `namespaces/kurumi/`: Namespace と Pod Security のポリシー
- `main.mcl`, `mcl.toml`, `mcl.lock`: MCL の依存関係とスキーマ

通常の変更は `mcl check k8s/apps/<name>/main.mcl`、依存更新は `mise run update:k8s`、全体レンダリングは `mise run snapshot` で検証します。初回クラスタ構築は PR の順序と `bootstrap/` の手順に従います。既存データは復元試験に合格するまで初期化しません。

## クラスタ構成

| HostName | OS          | Role         | Persistent storage |
| :------- | :---------- | :----------- | :----------------- |
| cake     | Talos Linux | ControlPlane | Piraeus SSD, Longhorn |
| hotate   | Talos Linux | ControlPlane | Piraeus SSD, Longhorn |
| lemon    | Talos Linux | ControlPlane | Piraeus SSD, Longhorn |
| rusk     | Talos Linux | Worker       | Piraeus HDD |
