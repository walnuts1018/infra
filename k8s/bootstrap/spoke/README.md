# Managed Agent

初回のみ、対象の Talos クラスターを OpenTofu で構築し、Kubernetes API に管理端末から接続できる状態にする。berry の Principal と cert-manager は先に起動する。初回の CNI 導入前は Node が NotReady でも正常。対象 PR の main revision を checkout し、MCL lock を変更せずに使用する。初回の Manifest を公開する必要はない。

次のコマンドをリポジトリ直下で Bash から実行する。各 MCL entry は定常時に Argo CD CMP が使用するものと同一。MCL の create operation で CRD と本体を分け、CRD の確立後に本体を適用する。現在の chart 設定では create hook を使用しない。before/after が空でない場合は適用を停止し、そのリソースと待機条件を確認する。

```bash
set -euo pipefail
umask 077
cluster=biscuit # kurumi の構築時は kurumi に変更する
kubectl --context "$cluster" get nodes -o wide
kubectl --context "$cluster" get nodes -o json |
  jq -e --arg site "$cluster" 'all(.items[]; .status.nodeInfo.osImage|startswith("Talos")) and ([.items[].metadata.name]|sort == (if $site=="biscuit" then ["eclair"] else ["cake","hotate","lemon","rusk"] end))' >/dev/null
mcl fetch --all --locked --project-dir k8s --variant "$cluster" --jobs 2
workdir=$(mktemp -d)
trap 'rm -rf -- "$workdir"' EXIT
kubectl --context "$cluster" config view --minify --flatten --raw > "$workdir/kubeconfig"
k() { kubectl --kubeconfig "$workdir/kubeconfig" --context "$cluster" "$@"; }
entry="k8s/clusters/$cluster"
mcl render "$entry/namespaces/main.mcl" --parameter "cluster=\"$cluster\"" |
  k apply --server-side --field-manager=argocd-controller -f -

apply_mcl() {
  local component=$1 namespace=$2
  shift 2
  local output="$workdir/$component"
  mcl render "$entry/$component/main.mcl" --parameter "cluster=\"$cluster\"" --operation create --output-dir "$output" "$@"
  test ! -s "$output/before.yaml" && test ! -s "$output/after.yaml" || {
    echo "Inspect create hooks in $output before applying $component" >&2
    return 1
  }
  k config set-context "$cluster" --namespace="$namespace"
  if [ -s "$output/bootstrap.yaml" ]; then
    k apply --server-side --field-manager=argocd-controller -f "$output/bootstrap.yaml"
    k wait --for=condition=Established -f "$output/bootstrap.yaml" --timeout=120s
  fi
  k apply --server-side --field-manager=argocd-controller -f "$output/main.yaml"
}

if [ "$cluster" = kurumi ]; then
  apply_mcl cilium cilium-system --parameter bootstrap=true
else
  apply_mcl cilium cilium-system
fi
k -n cilium-system rollout status daemonset/cilium --timeout=600s
k wait --for=condition=Ready nodes --all --timeout=600s
apply_mcl csr-approver kube-system
k -n kube-system rollout status deployment/kubelet-csr-approver --timeout=300s

openssl rand -hex 32 | tr -d '\n' | k -n argocd create secret generic argocd-redis --from-file=auth=/dev/stdin
mise run agent:certificates "$cluster"
argocd-agentctl agent create "$cluster" --principal-context berry --principal-namespace argocd --tls-from-secret "$cluster-resource-tls" --ca-from-secret argocd-agent-ca
apply_mcl argocd argocd
k wait --for=condition=Established crd/applications.argoproj.io crd/applicationsets.argoproj.io crd/appprojects.argoproj.io --timeout=120s
apply_mcl agent argocd
k -n argocd rollout status deployment/argocd-agent-agent --timeout=300s
k -n argocd wait --for=create "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
k -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced "application/$cluster-agent" "application/$cluster-argocd" --timeout=300s
```

初回のみ Redis の認証情報を作成し、公式 argocd-agentctl で Principal に登録する。kurumi の初回は ServiceMonitor CRD 未導入のため bootstrap パラメーターを指定する。秘密鍵や Redis の認証情報は Git や MCL のレンダリング結果に含めない。以後は Argo CD のみで更新し、証明書更新時は同じ mise タスクを実行する。CA や JWT 鍵の再生成は行わない。
