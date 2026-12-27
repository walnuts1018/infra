set -eu
umask 077
base64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }
now=$(date +%s)
header=$(printf '%s' '{"alg":"RS256","typ":"JWT"}' | base64url)
payload=$(printf '{"iat":%s,"exp":%s,"iss":"1359159"}' "$((now - 60))" "$((now + 540))" | base64url)
unsigned="$header.$payload"
signature=$(printf '%s' "$unsigned" | openssl dgst -sha256 -sign /github-app/private_key | base64url)
token=$(curl --fail --silent --show-error --request POST --header "Authorization: Bearer $unsigned.$signature" --header 'Accept: application/vnd.github+json' --header 'X-GitHub-Api-Version: 2022-11-28' https://api.github.com/app/installations/69452561/access_tokens | jq -er '.token')
printf '%s' "$token" > /github-token/token
