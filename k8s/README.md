# Kubernetes

Kubernetesクラスタに適用されるManifest群です。

MCLやHelmの展開結果は、[`snapshot`ブランチの`k8s/manifests`](https://github.com/walnuts1018/infra/tree/snapshot/k8s/manifests)でクラスター別のKubernetes YAMLとして確認できます。

## ディレクトリ構成

MCLで記述しており、`mcl.toml`がプロジェクト設定、`cluster.mcl`がクラスタ定義の入口です。

- `apps`にはアプリケーションごとのManifestを配置します。各ディレクトリの`app.json`に対象クラスタと名前空間を宣言し、`app.mcl`でリソースを生成します。複数クラスタで使うアプリも1つのディレクトリで管理します。
- `clusters/<cluster>`には`berry`、`biscuit`、`kurumi`ごとに固有の設定を配置します。`namespaces`はNamespace台帳、`bootstrap`は初期構築用のリソース、`management`は`berry`が管理するArgo CD Applicationの生成です。
- `platform`にはArgo CDとArgo CD Agentの共通定義を配置します。
- `components`には複数アプリで共有するMCLの部品を配置します。
- `policies`には`mcl check`で実行する検証ルールを配置します。
- `bootstrap`にはクラスタ初期構築用のHelm values、Talos設定、手順書を配置します。
- `ci`にはCIで使う補助定義を配置します。
- `snapshots`は`mcl render`の出力先(Git管理外のレンダリング結果)です。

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

各ディレクトリ(`k8s/apps/*`)が管理するサービスの一覧です。

### システム・インフラ

- `actions-runner-controller` (GitHub Actions Runner Controller Operator)
- `actions-runners` (GitHub Actions Self-hosted Runner Scale Sets)
- `api-server-proxy`
- `api-server-service-account-issuer-discovery`
- `argo-workflows` (Argo Workflows Controller / Workflow Archive)
- `argocd-proxy`
- `biscuit-network`
- `burrito`
- `cert-manager`
- `cilium`
- `cilium-hubble-oauth2-proxy`
- `cilium-ipaddress`
- `clusterissuer`
- `coredns`
- `descheduler`
- `eck-operator` (Elastic Cloud on Kubernetes Operator)
- `envoy-gateway`
- `envoy-gateway-class`
- `external-dns-cloudflare`
- `external-dns-coredns`
- `external-secrets`
- `external-secrets-store`
- `external-snapshotter`
- `ghcr-login-secret`
- `ipv6-prefix-operator`
- `keda`
- `keda-http-addon`
- `kube-oidc-proxy`
- `kube-system-coredns`
- `kubelet-csr-approver`
- `kubevirt`
- `longhorn`
- `longhorn-backup`
- `longhorn-oauth2-proxy`
- `nvidia-gpu-operator`
- `piraeus-datastore`
- `pomerium`
- `priorities`
- `reloader`
- `renovate`
- `trust-manager`
- `velero`
- `vertical-pod-autoscaler`
- `zitadel-kubernetes-rbac`

### モニタリング・オブザーバビリティ

- `blackbox-exporter`
- `ephemeral-storage-metrics`
- `grafana`
- `grafana-operator`
- `kube-state-metrics`
- `kubernetes-control-plane-metrics`
- `loki`
- `mcp-grafana`
- `metrics-server`
- `opencost`
- `opentelemetry-collectors`
- `opentelemetry-instrumentations`
- `opentelemetry-operator`
- `prometheus-node-exporter`
- `prometheus-operator-crds`
- `pyroscope`
- `smartctl-exporter`
- `snmp-exporter`
- `tempo`
- `victoria-metrics`

### データベース・ストレージ

- `biscuit-seaweedfs`
- `cloudnative-pg`
- `cloudnative-pg-barman-cloud-plugin`
- `cloudnative-pg-image-catalog`
- `kafka-operator`
- `postgresql-default`
- `qdrant`
- `rabbitmq-cluster-operator`
- `rabbitmq-default`
- `rabbitmq-topology-operator`
- `samba`
- `scylla-cluster-default`
- `scylla-manager`
- `scylla-operator`
- `seaweedfs-default`
- `seaweedfs-default-backup`
- `seaweedfs-operator`
- `tidb-operator`
- `tikv-cluster`
- `valkey-operator`

### アプリケーション

- `agr`
- `coder`
- `coder-workspaces`
- `esp32-thermohygrometer-exporter`
- `health-connect`
- `horse`
- `http-dump` (<https://httptest.walnuts.dev>)
- `ipu`
- `maps`
- `mcl-playground-api`
- `mcl-website`
- `misskey` (<https://misskey.walnuts.dev>)
- `netbird`
- `netbox`
- `oekaki-dengon-game` (<https://oekaki.walnuts.dev/public>)
- `penpot`
- `picca`
- `picca-dev`
- `prfexample`
- `rikka`
- `shumoku`
- `ubuntu-test`
- `visual-regression-tracker`
- `walnuk` (<https://waln.uk>)
- `walnuts-dev` (<https://walnuts.dev>)
- `walnuts-mail`
- `zitadel`
