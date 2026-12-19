# Managed Agent

biscuit の構築用変更を main にマージした後、そのリビジョンの手順を使用する。初回のみ、対象の Talos クラスターを OpenTofu で構築し、Kubernetes API に管理端末から接続できる状態にする。berry の Principal と cert-manager は先に起動する。初回の CNI 導入前は Node が NotReady でも正常。対象 PR の main revision を checkout し、MCL lock を変更せずに使用する。初回の Manifest を公開する必要はない。

次のコマンドをリポジトリ直下で Bash から実行する。MCL の create operation で bootstrap phase があれば先に適用する。Argo CD の CRD は main phase に含まれるため、Agent の起動前に確立を待つ。現在の chart 設定では create hook を使用しない。before/after が空でない場合は適用を停止し、そのリソースと待機条件を確認する。

```bash
set -euo pipefail
umask 077
cluster=biscuit
kubectl --context "$cluster" get nodes -o wide
kubectl --context "$cluster" get nodes -o json |
  jq -e 'all(.items[]; .status.nodeInfo.osImage|startswith("Talos")) and ([.items[].metadata.name] == ["eclair"])' >/dev/null
mcl fetch --all --locked --project-dir k8s --variant "$cluster" --jobs 2
workdir=$(mktemp -d)
trap 'rm -rf -- "$workdir"' EXIT
kubectl --context "$cluster" config view --minify --flatten --raw > "$workdir/kubeconfig"
k() { kubectl --kubeconfig "$workdir/kubeconfig" --context "$cluster" "$@"; }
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
entry="k8s/clusters/$cluster"
mcl render "$entry/namespaces/main.mcl" --parameter "cluster=\"$cluster\"" |
  k apply --server-side --field-manager=argocd-controller -f -

apply_mcl() {
  local component=$1 namespace=$2
  local output="$workdir/$component"
  mcl render "$entry/$component/main.mcl" --parameter "cluster=\"$cluster\"" --operation create --output-dir "$output"
  test ! -s "$output/before.yaml" && test ! -s "$output/after.yaml" || {
    echo "Inspect create hooks in $output before applying $component" >&2
    return 1
  }
  k config set-context "$cluster" --namespace="$namespace"
  if [ -s "$output/bootstrap.yaml" ]; then
    k apply --server-side --field-manager=argocd-controller -f "$output/bootstrap.yaml"
    wait_condition Established 120 -f "$output/bootstrap.yaml"
  fi
  k apply --server-side --field-manager=argocd-controller -f "$output/main.yaml"
}

apply_mcl cilium cilium-system
k -n cilium-system rollout status daemonset/cilium --timeout=600s
wait_condition Ready 600 nodes
apply_mcl csr-approver kube-system
k -n kube-system rollout status deployment/kubelet-csr-approver --timeout=300s

redis=$(k -n argocd get secret argocd-redis --ignore-not-found -o name)
if [ -z "$redis" ]; then
  openssl rand -hex 32 | tr -d '\n' | k -n argocd create secret generic argocd-redis --from-file=auth=/dev/stdin
fi
mise run agent:certificates "$cluster"
registration=$(kubectl --context berry -n argocd get secret "cluster-$cluster" --ignore-not-found -o name)
if [ -z "$registration" ]; then
  argocd-agentctl agent create "$cluster" --principal-context berry --principal-namespace argocd --tls-from-secret "$cluster-resource-tls" --ca-from-secret argocd-agent-ca
fi
apply_mcl argocd argocd
wait_condition Established 120 crd/applications.argoproj.io crd/applicationsets.argoproj.io crd/appprojects.argoproj.io
apply_mcl agent argocd
k -n argocd rollout status deployment/argocd-agent-agent --timeout=300s
k -n argocd wait --for=create "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
k -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
```

初回のみ Redis の認証情報を作成し、公式 argocd-agentctl で Principal に登録する。秘密鍵や Redis の認証情報は Git や MCL のレンダリング結果に含めない。以後は Argo CD のみで更新し、証明書更新時は同じ mise タスクを実行する。CA や JWT 鍵の再生成は行わない。
