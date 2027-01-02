# berry

`nix/berry` の ARM64 イメージで cheese を構築し、管理端末の kubeconfig に berry context を設定する。以下は初回構築用。中断時は同じクラスタでこのブロックを再実行する。作成済みの Secret は再利用し、起動後に失った秘密鍵は再生成しない。OpenSSL 3、MCL、kubectl、jq を使用する。

```bash
set -euo pipefail
umask 077
workdir=$(mktemp -d)
trap 'rm -rf -- "$workdir"' EXIT
mcl fetch --all --locked --project-dir k8s --variant berry --jobs 2
k() { kubectl --context berry "$@"; }
# A new object may have status.conditions: null, which breaks kubectl wait.
wait_condition() {
  local type=$1 deadline=$((SECONDS + $2)) ready
  shift 2
  while (( SECONDS < deadline )); do
    ready=$(k get "$@" --request-timeout=15s -o json | jq -r --arg type "$type" '
      (.items // [.]) | length > 0 and all(.[];
        . as $obj | any(.status.conditions[]?;
          .type == $type and .status == "True" and
          (.observedGeneration // $obj.status.observedGeneration // $obj.metadata.generation) >= $obj.metadata.generation))') || return 1
    if [ "$ready" = true ]; then return 0; fi
    sleep 2
  done
  echo "Timed out waiting for $type: $*" >&2
  return 1
}
k get nodes -o wide
mcl render k8s/clusters/berry/namespaces --parameter 'cluster="berry"' |
  k apply --server-side --field-manager=argocd-controller -f -
mcl render k8s/apps/cert-manager --parameter 'cluster="berry"' --operation create --output-dir "$workdir/cert-manager"
test ! -s "$workdir/cert-manager/before.yaml"
test ! -s "$workdir/cert-manager/after.yaml"
if [ -s "$workdir/cert-manager/bootstrap.yaml" ]; then
  k apply --server-side --field-manager=argocd-controller -f "$workdir/cert-manager/bootstrap.yaml"
  wait_condition Established 120 -f "$workdir/cert-manager/bootstrap.yaml"
fi
k apply --server-side --field-manager=argocd-controller -f "$workdir/cert-manager/main.yaml"
wait_condition Available 300 -n cert-manager deployment
wait_condition Established 120 crd/certificates.cert-manager.io crd/issuers.cert-manager.io
(
  # Reuse completed steps on retry. Never recreate credentials on a running installation.
  keys=(berry-agent-issuer berry-resource-issuer berry-ui-issuer argocd-agent-ca argocd-agent-resource-ca argocd-agent-jwt argocd-redis)
  active=$(k -n argocd get deployment argocd-repo-server --ignore-not-found -o name)
  if [ -n "$active" ]; then k -n argocd get secret "${keys[@]}" -o name >/dev/null; fi
  existing=$(k -n argocd get secret "${keys[@]}" --ignore-not-found -o name)
  has_secret() { grep -Fxq "secret/$1" <<<"$existing"; }
  if has_secret argocd-agent-ca && ! has_secret berry-agent-issuer; then
    echo 'Missing berry-agent-issuer: recover the original CA before continuing' >&2
    exit 1
  fi
  work=$(mktemp -d)
  trap 'rm -rf -- "$work"' EXIT
  for ca in agent ui resource; do
    if has_secret "berry-$ca-issuer"; then continue; fi
    openssl req -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -x509 -days 3650 \
      -subj "/CN=berry-$ca" -addext basicConstraints=critical,CA:TRUE,pathlen:0 \
      -addext keyUsage=critical,keyCertSign,cRLSign -keyout "$work/$ca.key" -out "$work/$ca.crt"
    k -n argocd create secret tls "berry-$ca-issuer" --cert="$work/$ca.crt" --key="$work/$ca.key"
  done
  if ! has_secret argocd-agent-resource-ca; then
    k -n argocd get secret berry-resource-issuer -o jsonpath='{.data.tls\.crt}' |
      openssl base64 -d -A |
      k -n argocd create secret generic argocd-agent-resource-ca --from-file=ca.crt=/dev/stdin
  fi
  issuer=$(k -n argocd get secret berry-agent-issuer -o jsonpath='{.data.tls\.crt}')
  test -n "$issuer"
  if has_secret argocd-agent-ca; then
    test "$issuer" = "$(k -n argocd get secret argocd-agent-ca -o jsonpath='{.data.ca\.crt}')"
  else
    printf '%s' "$issuer" | openssl base64 -d -A |
      k -n argocd create secret generic argocd-agent-ca --from-file=ca.crt=/dev/stdin
  fi
  if ! has_secret argocd-agent-jwt; then
    openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 | k -n argocd create secret generic argocd-agent-jwt --from-file=jwt.key=/dev/stdin
  fi
  if ! has_secret argocd-redis; then
    openssl rand -hex 32 | tr -d '\n' | k -n argocd create secret generic argocd-redis --from-file=auth=/dev/stdin
  fi
)
k apply --server-side --field-manager=argocd-controller -f k8s/bootstrap/berry/certificates.yaml
wait_condition Ready 300 -f k8s/bootstrap/berry/certificates.yaml
mcl render k8s/platform/argocd --parameter 'cluster="berry"' --operation create --output-dir "$workdir/argocd"
test ! -s "$workdir/argocd/before.yaml"
test ! -s "$workdir/argocd/after.yaml"
if [ -s "$workdir/argocd/bootstrap.yaml" ]; then
  k apply --server-side --field-manager=argocd-controller -f "$workdir/argocd/bootstrap.yaml"
  wait_condition Established 120 -f "$workdir/argocd/bootstrap.yaml"
fi
k -n argocd apply --server-side --field-manager=argocd-controller -f "$workdir/argocd/main.yaml"
wait_condition Established 120 crd/applications.argoproj.io crd/applicationsets.argoproj.io crd/appprojects.argoproj.io
k -n argocd rollout status deploy/argocd-repo-server --timeout=300s
k -n argocd apply --server-side -f k8s/bootstrap/berry/root.yaml
k -n argocd wait --for=create application/berry-namespaces application/berry-argocd application/berry-principal application/berry-resources application/berry-cert-manager application/berry-reloader --timeout=300s
k -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced application/berry-namespaces application/berry-argocd application/berry-principal application/berry-resources application/berry-cert-manager application/berry-reloader --timeout=300s
k -n argocd rollout status deploy/argocd-agent-principal --timeout=300s
```

以後は berry-root が Argo CD 自身、Principal、cert-manager、Reloader を同期する。初回の mcl render は定常時の Argo CD CMP と同じ MCL entry と lock を参照する。Helm CLI と Helm release は不要。MCL の create operation で bootstrap phase があれば先に適用する。現在の chart では CRD は main phase に含まれるため、対応するカスタムリソースの適用前に CRD の確立を待つ。現在の構成では初回に必要な秘密情報は手動で投入し、chart の初期化 Job は使用しない。cert-manager はリーフを自動更新し、Reloader は argocd namespace の対象証明書を参照するワークロードを再起動する。CA は手動で作成した信頼ルートで、自動更新の対象外。CA、JWT、Redis 認証情報は K3s のデータストアに保持する。10年の期限前に別途信頼移行を行う。Spoke の証明書は `berry` の `argocd-agent-cert-sync` CronJob が 6 時間ごとに `kurumi` と `biscuit` へ自動配布する。証明書の発行自体は cert-manager が行う。CA 秘密鍵を Spoke に配布しない。

管理 UI は `kubectl --context berry -n argocd port-forward svc/argocd-server 8443:443` でアクセス可能。

## 管理端末の berry 接続を更新する

[K3s の管理者 kubeconfig](https://docs.k3s.io/cluster-access) はサーバーの起動時に更新されるが、Mac にコピーした証明書は更新されない。期限切れでも cheese に SSH できれば再取得できる。上の初回構築や CA の再生成は繰り返さない。

初回に登録した SSH ホスト鍵を使い、リポジトリ直下で実行する。`~/.kube/berry` は berry 専用とする。既存の API CA が変わった場合や、新しい認証情報で cheese を確認できない場合は置き換えない。

```bash
(
  set -euo pipefail
  umask 077
  mkdir -p "$HOME/.kube"
  cfg="$HOME/.kube/berry"
  tmp=$(mktemp -d "$HOME/.kube/.berry.XXXXXX")
  trap 'rm -rf -- "$tmp"' EXIT
  ssh -o StrictHostKeyChecking=yes root@192.168.110.14 'cat /etc/rancher/k3s/k3s.yaml' > "$tmp/k3s"
  view() { mise exec -- kubectl --kubeconfig="$1" config view --raw -o json; }
  view "$tmp/k3s" | jq -e '
    .clusters[0].cluster.server="https://192.168.110.14:6443" |
    .clusters[0].name="berry" | .users[0].name="berry" |
    .contexts[0].name="berry" | .contexts[0].context.cluster="berry" |
    .contexts[0].context.user="berry" | ."current-context"="berry"' > "$tmp/berry"
  if [ -e "$cfg" ]; then
    view "$cfg" | jq -e --slurpfile new "$tmp/berry" '
      (.clusters | length) == 1 and .clusters[0].name == "berry" and
      .clusters[0].cluster["certificate-authority-data"] != null and
      .clusters[0].cluster["certificate-authority-data"] == $new[0].clusters[0].cluster["certificate-authority-data"]' >/dev/null
  fi
  mise exec -- kubectl --kubeconfig="$tmp/berry" get nodes -o json |
    jq -e '(.items|length)==1 and .items[0].metadata.name=="cheese" and (.items[0].status.nodeInfo.osImage|startswith("NixOS"))'
  mv "$tmp/berry" "$cfg"
)
```

新しいシェルでは `export KUBECONFIG="$HOME/.kube/berry:${KUBECONFIG:-$HOME/.kube/config}"` で他の context と併用する。サーバー側の証明書も期限切れなら、SSH で `k3s certificate check` を確認し、メンテナンス時に `systemctl restart k3s` で更新してから再取得する。

Spoke の証明書更新は `berry` の `argocd-agent-cert-sync` CronJob(`k8s/clusters/berry/resources/app.mcl`)が `kurumi` と `biscuit` に対して 6 時間ごとに自動実行する。`biscuit` 側の自動同期を有効にするには、`biscuit` の `argocd-agent-cert-sync-token` Secret から作成した kubeconfig を `berry` の `argocd` Namespace に `biscuit-cert-sync-kubeconfig` Secret として投入する。

## GitHub Webhook の同期とローテーション

GitHub リポジトリ(`walnuts1018/infra`)の Webhook 設定(`https://argocd.walnuts.dev/api/webhook` と `https://argocd.walnuts.dev/api/applicationset/webhook`)とシークレット生成は OpenTofu([terraform/stacks/apps/argocd-webhook.tf](../../../terraform/stacks/apps/argocd-webhook.tf))で管理する。生成したシークレットは 1Password の `terraform-argocd-webhook-secret` アイテムに保存される。

`berry` の `argocd-secret` の `webhook.github.secret` を更新すると、`argocd-applicationset-controller` は Reloader の `secret.reloader.stakater.com/reload: argocd-secret` アノテーションで自動再起動する。シークレットをローテーションするときは `tofu apply -replace=random_id.argocd_webhook` を実行し、`argocd-secret` の値を更新する。
# Argo CDの管理者アカウントの緊急復旧

ZITADEL SSOを利用できない場合は、berryで`kubectl -n argocd edit configmap argocd-cm`を実行し、`admin.enabled`を一時的に`"true"`へ変更します。SSOの復旧後はGitOpsの設定を再適用して管理者アカウントを無効に戻します。
