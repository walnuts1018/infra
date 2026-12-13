# berry

`nix/berry` の ARM64 イメージで cheese を構築し、管理端末の kubeconfig に berry context を設定する。以下は初回だけ実行する。OpenSSL 3、MCL、kubectl、jq を使用する。

```bash
set -euo pipefail
umask 077
k() { kubectl --context berry "$@"; }
mise run fetch:bootstrap
k get nodes -o wide
k create namespace argocd
k label namespace argocd pod-security.kubernetes.io/enforce=baseline
k create namespace cert-manager
mcl render --phase bootstrap k8s/bootstrap/cert-manager/main.mcl | k apply --server-side --field-manager=argocd-controller -f -
mcl render k8s/bootstrap/cert-manager/main.mcl | k -n cert-manager apply --server-side --field-manager=argocd-controller -f -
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
k apply --server-side --field-manager=argocd-controller -f k8s/bootstrap/berry/resources/certificates.yaml
k -n argocd wait --for=condition=Ready certificate --all --timeout=300s
mcl render --phase bootstrap k8s/bootstrap/argocd/berry/main.mcl | k apply --server-side --field-manager=argocd-controller -f -
k wait --for=condition=Established crd/applications.argoproj.io crd/applicationsets.argoproj.io crd/appprojects.argoproj.io --timeout=120s
mcl render k8s/bootstrap/argocd/berry/main.mcl | k -n argocd apply --server-side --field-manager=argocd-controller -f -
k wait --for=condition=Established crd/applications.argoproj.io crd/applicationsets.argoproj.io crd/appprojects.argoproj.io --timeout=120s
k -n argocd rollout status deploy/argocd-repo-server --timeout=300s
k -n argocd apply --server-side -f k8s/_argocd/managed/berry/root.yaml
k -n argocd wait --for=create application/berry-argocd application/berry-principal application/berry-resources application/berry-cert-manager application/berry-reloader --timeout=300s
k -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced application/berry-argocd application/berry-principal application/berry-resources application/berry-cert-manager application/berry-reloader --timeout=300s
k -n argocd rollout status deploy/argocd-agent-principal --timeout=300s
```

以後は berry-root が Argo CD 自身、Principal、cert-manager、Reloader を同期する。初回と通常の同期は同じ MCL の main.mcl を使用し、Helm release は作成しない。cert-manager はリーフを自動更新し、Reloader は argocd namespace の対象証明書を参照するワークロードを再起動する。CA は手動で作成した信頼ルートで、自動更新の対象外。CA、JWT、Redis 認証情報は K3s のデータストアに保持する。10年の期限前に別途信頼移行を行う。Spoke の証明書は毎月 `mise run agent:certificates <cluster>` で配布する。証明書の発行自体は cert-manager が行う。CA 秘密鍵を Spoke に配布しない。

管理 UI は `kubectl --context berry -n argocd port-forward svc/argocd-server 8443:443` でアクセス可能。
