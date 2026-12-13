# biscuit

## biscuit / eclair の適用順序

この差分は berry 稼働後、既存 kurumi の変更前に適用します。対象は eclair 1台だけ。OS は既存 SSD、バックアップは HDD、USB は対象外です。現行 kurumi の Argo CD、OIDC、Burrito、データに依存せず、クラスター管理者権限を Burrito に渡しません。管理端末からの AWS SSO と 1Password アプリ連携が必要です。

1. berry API、ローカル管理者経路、Agent 用 PKI の復元可否を確認。VyOS の eclair DHCP 予約、正逆引き、管理端末の許可元 IP、S3 用アドレスの未使用、BGP フィルターを確認してください。現物の SSD と HDD はパッチ内の WWID・バイト数で照合し、違う場合は停止。旧 MinIO に唯一のバックアップが残る場合は別媒体に退避。
2. 1Password の `k8s-management` に `terraform-talos-biscuit` の `state_passphrase` を用意。既存 state がある場合は初期化や鍵の再発行は禁止。個人アカウントで `k8s-management` と `kurumi` の両 vault にアクセスできること。通常は shared Talos 作業手順のとおり手元で実行します。

```sh
set -euo pipefail
umask 077
export AWS_PROFILE=walnuts1018
unset OP_CONNECT_HOST OP_CONNECT_TOKEN OP_SERVICE_ACCOUNT_TOKEN
export OP_ACCOUNT="$(op --account my account get --format json | jq -er .id)"
export TF_VAR_state_passphrase="$(op --account my item get terraform-talos-biscuit --vault k8s-management --fields state_passphrase --reveal)"
test -n "$TF_VAR_state_passphrase"
cd terraform/stacks/talos-biscuit
tofu init -lockfile=readonly
tofu validate
tofu apply -exclude=module.talos.module.primary
tofu output -json boot_iso_urls | jq -er .eclair
```

3. 表示された ISO で eclair のみ起動。Maintenance Mode のコンソールで IP と証明書の fingerprint を確認。以下は初回専用。`talosctl get disks` と `get links` の結果をコンソールと照合し、2台の対象ディスクの容量・WWID、NIC、USB 起動であることを確認。署名済み構成や既存パーティションの消去が必要なら、対象を人が再確認するまで進めない。OS の `wipe` は無効で、通常の apply で強制初期化はしません。

```sh
talosctl -n 192.168.0.15 get disks --insecure -o yaml
talosctl -n 192.168.0.15 get links --insecure
tofu output -json machine_configurations | jq -er .eclair | talosctl validate --config /dev/stdin --mode metal --strict
```

以下は現物を照合した後にのみ実行。fingerprint はコンソールで確認した値を使用してください。

```sh
: "${ECLAIR_FINGERPRINT:?console fingerprint required}"
tofu output -json machine_configurations | jq -er .eclair |
  talosctl -n 192.168.0.15 apply-config --insecure --cert-fingerprint "$ECLAIR_FINGERPRINT" -f -
```

SSD から再起動し Talos API が認証付きで応答することを確認してから通常の `tofu apply` を実行。初回の取得先は既存設定と別のディレクトリを使います。

```sh
work="$(mktemp -d)"
export TALOSCONFIG="$work/talosconfig"
tofu output -raw talosconfig > "$TALOSCONFIG"
talosctl -n 192.168.0.15 version
tofu apply
talosctl -n 192.168.0.15 get volumestatus
talosctl -n 192.168.0.15 get mountstatus
talosctl -n 192.168.0.15 kubeconfig "$work/kubeconfig" --force-context-name biscuit
export KUBECONFIG="$work/kubeconfig:${KUBECONFIG:-$HOME/.kube/config}"
kubectl --context biscuit config view --minify -o jsonpath='{.clusters[0].cluster.server}'
kubectl --context berry get --raw=/readyz
cd ../../..
```

Cilium と CSR Approver を初回だけ手動適用する。Talos の Kubernetes API が応答してから実施する。Argo CD も同じ MCL 定義を同期する。

```bash
set -euo pipefail
mise run fetch:bootstrap
kubectl --context biscuit apply --server-side -f k8s/bootstrap/talos/namespaces.yaml
mcl render k8s/bootstrap/cilium/biscuit/main.mcl | kubectl --context biscuit -n cilium-system apply --server-side --field-manager=argocd-controller -f -
mcl render k8s/bootstrap/csr-approver/biscuit/main.mcl | kubectl --context biscuit -n kube-system apply --server-side --field-manager=argocd-controller -f -
kubectl --context biscuit -n cilium-system rollout status daemonset/cilium --timeout=600s
kubectl --context biscuit wait --for=condition=Ready nodes --all --timeout=600s
```

[Agent の初回構築手順](../spoke/README.md) を biscuit context で実行する。

```sh
kubectl --context biscuit get nodes -o wide
kubectl --context biscuit -n cilium-system get ciliumbgpnodeconfigs
kubectl --context berry -n argocd get applications
```

- 管理用設定ファイルは所有者のみ読める場所に移動・保管し、不要な一時コピーを残さない。以後は通常の `tofu plan` / `tofu apply`。初回以外は `-exclude` 不要。1台の停止中はサービスも止まるため、バックアップ中に OS を更新しない。
- 合格条件: `biscuit` のみ eclair 1台 Ready、認証付き API は本人の管理端末のみから到達、Pod から CoreDNS と API が利用可能。SSD は ETCD 8 GiB、CRI 48 GiB、EPHEMERAL 32 GiB、残りに 80 GiB 以上の metadata、別 HDD に data。両方の XFS mount を確認。Kubelet は Talos 標準の /var/mnt 伝播を使用。Cilium Host Firewall は監査手順を踏み、コンソールから復旧可能な状態でラベルを付けてください。
- 問題時は新規同期を止め、原因を確認してから同期を再開。証明書エラーで別 CA を作らないこと。再構築が必要でも HDD とメタデータ領域を初期化せず、暗号化 state・既存 Talos の認証情報を使用。旧 kurumi の経路とデータを切り替えない。
- ローカル検証: Talos v1.14.8 の metal strict validation、OpenTofu 1.13.1 の fmt と readonly init、Cilium chart 1.20.5 render、Argo CD MCL Plugin v0.3.0 で cilium.io/v2 の 5 リソースを公式 CRD と照合し generate と inputs を実行。ネットワーク制約のため 5 つの CRD は HTTPS で別途取得し SHA-256 で照合。OpenTofu の実 provider 起動はこの環境の Unix socket 制約で不可のため CI で validate を必須とします。実機の起動・経路・資格情報は未検証です。
