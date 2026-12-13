# Managed Agent

CNI の起動後、管理用 Mac から `mise run agent:join biscuit` または `mise run agent:join kurumi` を実行する。対応する Talos context と `berry` の両方が必要。旧 Ubuntu 環境は対象外。Helmfile はテンプレート生成のみに使い、Helm リリースを作らない。

`cluster-<name>` Secret は Resource Proxy を参照し、`argocd.argoproj.io/skip-reconcile: "true"` を持つ。Spoke で実行する Application は `argocd` Namespace に置き、`argocd-agent: "true"` ラベルを付け、`spec.project` と `spec.destination.name` を同じクラスター名にする。Application Controller・Repo Server・MCL CMP は Spoke 内で実行する。
