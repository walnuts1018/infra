# Kubernetes

Kubernetes クラスタに適用される Manifest 群です。

MCLやHelmの展開結果は、[`snapshot`ブランチの`k8s/manifests`](https://github.com/walnuts1018/infra/tree/snapshot/k8s/manifests)でクラスター別のKubernetes YAMLとして確認できます。

## ディレクトリ構成

MCLで記述しており、`mcl.toml`がプロジェクト設定、`cluster.mcl`がクラスタ定義の入口です。

- `apps`: アプリケーションごとのManifest。各ディレクトリの`app.json`に対象クラスタと名前空間を宣言し、`app.mcl`でリソースを生成します。複数クラスタで使うアプリも1つのディレクトリで管理します。
- `clusters/<cluster>`: `berry`、`biscuit`、`kurumi`ごとに固有の設定です。`namespaces`はNamespace台帳、`bootstrap`は初期構築用のリソース、`management`は`berry`が管理するArgo CD Applicationの生成です。
- `platform`: Argo CDとArgo CD Agentの共通定義
- `components`: 複数アプリで共有するMCLの部品
- `policies`: `mcl check`で実行する検証ルール
- `bootstrap`: クラスタ初期構築用のHelm values、Talos設定、手順書
- `ci`: CIで使う補助定義
- `snapshots`: `mcl render`の出力先(Git管理外のレンダリング結果)

## 新しいアプリの追加

1. `apps/<name>/app.json`に`name`、`namespace`、`clusters`を書きます。
2. `apps/<name>/app.mcl`にリソースを書きます。公式のHelm Chartがある場合は、Helm Chartをレンダリングしてパッチします。
3. `clusters/<cluster>/namespaces/namespaces.mcl`に対象のNamespaceを追加します。
4. ローカルで検証します。

## ローカル検証

```sh
mise run fetch:k8s
mise run fmt:mcl:check
cd k8s
mcl check --all --jobs 2
mcl lint --all --jobs 2
mcl render --all --redact-secrets --output-dir snapshots/ --jobs 2
```

## クラスタ構成

`kurumi`、`biscuit`、`berry`の各クラスタとノードの詳細は[clusters.md](./clusters.md)を参照してください。

## 稼働サービス

### システム・インフラ

- **actions-runner-controller**: GitHub Actions Runner Controller (ARC) Operator
- **actions-runners**: GitHub Actions Self-hosted Runner Scale Sets (Small / Large)
- **api-server-proxy**
- **api-server-service-account-issuer-discovery**
- **argo-workflows**: Namespaceをまたいで共有するArgo Workflows ControllerとWorkflow Archive
- **argocd-proxy**
- **cert-manager**
- **cilium**
- **cilium-hubble-oauth2-proxy**: Cilium Hubble UI の OAuth2 Proxy
- **cilium-ipaddress**: Cilium LB 用 の IP アドレス管理
- **cloudflare-tunnel**: Cloudflare Tunnel Resource
- **cloudflare-tunnel-operator**: Cloudflare TunnelをCustom Resourceから自動作成
- **cluster-api-operator**
- **clusterissuer**
- **coredns**
- **descheduler**
- **envoy-gateway**
- **envoy-gateway-class**
- **external-dns**
- **external-secrets**
- **external-secrets-store**: External Secrets のOnePassword プロバイダー
- **eck-operator**: Elastic 公式の Elastic Cloud on Kubernetes Operator
- **external-snapshotter**
- **ghcr-login-secret**
- **kube-virt**
- **local-path-provisioner**
- **longhorn**
- **longhorn-backup**: Longhorn バックアップ設定
- **longhorn-backup-validate**
- **longhorn-backup-validate-template**
- **longhorn-oauth2-proxy**: Longhorn UI の OAuth2 Proxy
- **mcs-api**
- **nvidia-gpu-operator**
- **priorities**: Pod 優先度クラスの設定
- **renovate**: Self-hosted Renovate
- **tailscale**
- **trust-manager**
- **velero**

### モニタリング・オブザーバビリティ

- **blackbox-exporter**
- **ephemeral-storage-metrics**
- **grafana**
- **kube-state-metrics**
- **loki**
- **metrics-server**
- **opencost**
- **opentelemetry-collectors**
- **opentelemetry-instrumentations**
- **opentelemetry-operator**
- **prometheus-node-exporter**
- **prometheus-operator-crds**
- **pyroscope**
- **smartctl-exporter**
- **snmp-exporter**
- **tempo**
- **victoria-metrics**

### データベース・ストレージ

- **cloudnative-pg**: PostgreSQL オペレーター
- **cloudnative-pg-barman-cloud-plugin**: PostgreSQL バックアッププラグイン
- **cloudnative-pg-image-catalog**
- **minio-default-backup**
- **moco**: MySQL オペレーター
- **postgresql-default**: 複数サービスで共用の PostgreSQL インスタンス
- **rabbitmq-cluster-operator**
- **rabbitmq-default**
- **rabbitmq-topology-operator**
- **samba**
- **scylla-manager**
- **scylla-node-config**
- **scylla-operator**
- **seaweedfs-default**
- **seaweedfs-operator**
- **stalwart-search**: Stalwart の全文検索用 Elasticsearch クラスター

### アプリケーション

- **affine**: ノート
- **esp32-thermohygrometer-exporter**: ESP32 の温湿度データを OpenTelemetry にエクスポート
- **github-readme-stats**
- **http-dump**: HTTP テスト用サイト / <https://httptest.walnuts.dev>
- **ipu**: IPU Doc
- **komga**: 電子書籍管理 / <https://komga.org/>
- **machine-status-api**: GPIOで物理サーバーを起動するためのAPIサーバー
- **misskey**: <https://misskey.walnuts.dev>
- **mucaron**: 音楽アプリ
- **oekaki-dengon-game**: NF2023で開催したお絵描き伝言ゲーム / <https://oekaki.walnuts.dev/public>
- **openchokin**: 家計簿アプリ
- **prfexample**
- **stalwart**
- **ubuntu-test**: テスト・デバッグ用のコンテナ
- **walnuk**: 短縮URLサービス <https://waln.uk>
- **walnuts-dev**: <https://walnuts.dev>
- **warrior**
- **zitadel**: 自宅IdP / Walnuts.devの各サービスにSSOを提供
