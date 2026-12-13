#!/usr/bin/env bash
set -euo pipefail
case "$(openssl version)" in
  "OpenSSL "[3-9].*) ;;
  *) echo 'OpenSSL 3+ required. On macOS: brew install openssl@3; export PATH="$(brew --prefix openssl@3)/bin:$PATH"' >&2; exit 1 ;;
esac
umask 077
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
vault=k8s-management
item=berry-identity
cd "$work"

case "${1:-}" in
  init)
    op --account my item list --vault "$vault" --format json |
      jq -e --arg name "$item" 'all(.[]; .title != $name)' >/dev/null
    for ca in agent ui; do
      openssl req -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -x509 -days 3650 \
        -subj "/CN=berry-$ca" -addext basicConstraints=critical,CA:TRUE,pathlen:0 \
        -addext keyUsage=critical,keyCertSign,cRLSign -keyout "$ca.key" -out "$ca.crt"
    done
    openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out jwt.key
    for site in berry biscuit kurumi; do openssl rand -hex 32 | tr -d '\n' > "$site.auth"; done
    ;;
  renew)
    op --account my document get "$item" --vault "$vault" --out-file previous.tar
    tar -xf previous.tar agent.crt agent.key ui.crt ui.key jwt.key berry.auth biscuit.auth kurumi.auth
    ;;
  *) exit 2 ;;
esac

issue() {
  local file=$1 name=$2 usage=$3 ca=${4:-agent}
  openssl req -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -x509 -days 365 \
    -CA "$ca.crt" -CAkey "$ca.key" -subj "/CN=$name" -keyout "$file.key" -out "$file.crt" \
    -addext basicConstraints=critical,CA:FALSE -addext keyUsage=critical,digitalSignature \
    -addext "extendedKeyUsage=$usage" -addext "subjectAltName=${5:-DNS:$name,DNS:$name.argocd.svc,DNS:$name.argocd.svc.cluster.local}"
  openssl verify -CAfile "$ca.crt" "$file.crt"
}

issue principal argocd-agent-principal serverAuth agent IP:192.168.0.14,DNS:argocd-agent-principal
issue resource argocd-agent-resource-proxy serverAuth
issue proxy argocd-agent-redis-proxy serverAuth
issue server argocd.local.walnuts.dev serverAuth ui DNS:argocd.local.walnuts.dev,DNS:argocd.walnuts.dev,DNS:argocd-server,DNS:argocd-server.argocd.svc,IP:192.168.0.14
for site in berry biscuit kurumi; do
  issue "$site-redis" argocd-redis serverAuth
done
for site in biscuit kurumi; do
  issue "$site-client" "$site" clientAuth
  issue "$site-resource" "$site" clientAuth
done
tar -cf identity.tar *.crt *.key *.auth
if [[ $1 == init ]]; then
  op --account my document create identity.tar --vault "$vault" --title "$item"
else
  op --account my document edit "$item" identity.tar --vault "$vault"
fi
