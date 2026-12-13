# berry

`nix/berry` の ARM64 イメージで cheese を構築し、管理端末の kubeconfig に berry context を設定する。以下は初回だけ実行する。OpenSSL 3、MCL、kubectl、jq を使用する。

```bash
set -euo pipefail
umask 077
workdir=$(mktemp -d)
trap 'rm -rf -- "$workdir"' EXIT
mcl fetch --all --locked --project-dir k8s --variant berry --jobs 2
k() { kubectl --context berry "$@"; }
k get nodes -o wide
mcl render k8s/clusters/berry/namespaces/main.mcl --parameter 'cluster="berry"' |
  k apply --server-side --field-manager=argocd-controller -f -
mcl render k8s/clusters/berry/cert-manager/main.mcl --parameter 'cluster="berry"' --operation create --output-dir "$workdir/cert-manager"
test ! -s "$workdir/cert-manager/before.yaml"
test ! -s "$workdir/cert-manager/after.yaml"
if [ -s "$workdir/cert-manager/bootstrap.yaml" ]; then
  k apply --server-side --field-manager=argocd-controller -f "$workdir/cert-manager/bootstrap.yaml"
  k wait --for=condition=Established -f "$workdir/cert-manager/bootstrap.yaml" --timeout=120s
fi
k apply --server-side --field-manager=argocd-controller -f "$workdir/cert-manager/main.yaml"
k -n cert-manager wait --for=condition=Available deployment --all --timeout=300s
k wait --for=condition=Established crd/certificates.cert-manager.io crd/issuers.cert-manager.io --timeout=120s
(
  work=$(mktemp -d)
  trap 'rm -rf -- "$work"' EXIT
  for ca in agent ui; do
    openssl req -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -x509 -days 3650 \
      -subj "/CN=berry-$ca" -addext basicConstraints=critical,CA:TRUE,pathlen:0 \
      -addext keyUsage=critical,keyCertSign,cRLSign -keyout "$work/$ca.key" -out "$work/$ca.crt"
    k -n argocd create secret tls "berry-$ca-issuer" --cert="$work/$ca.crt" --key="$work/$ca.key"
  done
  k -n argocd create secret generic argocd-agent-ca --from-file="ca.crt=$work/agent.crt"
)
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 | k -n argocd create secret generic argocd-agent-jwt --from-file=jwt.key=/dev/stdin
openssl rand -hex 32 | tr -d '\n' | k -n argocd create secret generic argocd-redis --from-file=auth=/dev/stdin
k apply --server-side --field-manager=argocd-controller -f k8s/bootstrap/berry/certificates.yaml
k -n argocd wait --for=condition=Ready certificate --all --timeout=300s
mcl render k8s/clusters/berry/argocd/main.mcl --parameter 'cluster="berry"' --operation create --output-dir "$workdir/argocd"
test ! -s "$workdir/argocd/before.yaml"
test ! -s "$workdir/argocd/after.yaml"
if [ -s "$workdir/argocd/bootstrap.yaml" ]; then
  k apply --server-side --field-manager=argocd-controller -f "$workdir/argocd/bootstrap.yaml"
  k wait --for=condition=Established -f "$workdir/argocd/bootstrap.yaml" --timeout=120s
fi
k -n argocd apply --server-side --field-manager=argocd-controller -f "$workdir/argocd/main.yaml"
k wait --for=condition=Established crd/applications.argoproj.io crd/applicationsets.argoproj.io crd/appprojects.argoproj.io --timeout=120s
k -n argocd rollout status deploy/argocd-repo-server --timeout=300s
k -n argocd apply --server-side -f k8s/bootstrap/berry/root.yaml
k -n argocd wait --for=create application/berry-namespaces application/berry-argocd application/berry-principal application/berry-resources application/berry-cert-manager application/berry-reloader --timeout=300s
k -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced application/berry-namespaces application/berry-argocd application/berry-principal application/berry-resources application/berry-cert-manager application/berry-reloader --timeout=300s
k -n argocd rollout status deploy/argocd-agent-principal --timeout=300s
```

以後は berry-root が Argo CD 自身、Principal、cert-manager、Reloader を同期する。初回の mcl render は定常時の Argo CD CMP と同じ MCL entry と lock を参照する。Helm CLI と Helm release は不要。MCL の create operation で bootstrap phase があれば先に適用する。現在の chart では CRD は main phase に含まれるため、対応するカスタムリソースの適用前に CRD の確立を待つ。現在の構成では初回に必要な秘密情報は手動で投入し、chart の初期化 Job は使用しない。cert-manager はリーフを自動更新し、Reloader は argocd namespace の対象証明書を参照するワークロードを再起動する。CA は手動で作成した信頼ルートで、自動更新の対象外。CA、JWT、Redis 認証情報は K3s のデータストアに保持する。10年の期限前に別途信頼移行を行う。Spoke の証明書は毎月 `mise run agent:certificates <cluster>` で配布する。証明書の発行自体は cert-manager が行う。CA 秘密鍵を Spoke に配布しない。

管理 UI は `kubectl --context berry -n argocd port-forward svc/argocd-server 8443:443` でアクセス可能。
