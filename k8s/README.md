# Kubernetes

- `bootstrap/`: berry の独立管理プレーンと Talos・Argo CD Agent の初期構築
- `clusters/berry/management/`: berry が管理するアプリケーションと各クラスタへの配置
- `clusters/<cluster>/bootstrap/`: 初回構築の検証用エントリーポイント
- `apps/<name>/app.json`: アプリケーションの配置メタデータ
- `apps/<name>/main.mcl`: ネイティブ MCL のマニフェスト
- `components/`: 共通 MCL モジュールと入力
- `clusters/<cluster>/namespaces/`: Namespace と Pod Security のポリシー
- `mcl.toml`, `mcl.lock`: 全アプリで共有するスキーマと依存バージョン

通常の変更は `mise run lint:k8s`、依存更新は `mise run update:k8s` で、全クラスタの配置を一括で検証・更新します。全体のレンダリングは `mise run snapshot`、初回クラスタ構築は PR の順序と `bootstrap/` の手順に従います。既存データは復元試験に合格するまで初期化しません。

## クラスタ構成

| HostName | OS          | Role         | Persistent storage |
| :------- | :---------- | :----------- | :----------------- |
| cake     | Talos Linux | ControlPlane | Piraeus SSD, Longhorn |
| hotate   | Talos Linux | ControlPlane | Piraeus SSD, Longhorn |
| lemon    | Talos Linux | ControlPlane | Piraeus SSD, Longhorn |
| rusk     | Talos Linux | Worker       | Piraeus HDD |
