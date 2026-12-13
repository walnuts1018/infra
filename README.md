<p align="center">
    <a href="https://walnuts.dev" alt="Walnuts.dev">
        <img src="./static/logo.png" alt="walnuts" width="430px" />
    </a>
</p>

<p align="center">
    <img src="https://argocd.walnuts.dev/api/badge?project=default&revision=true" alt="argocd project status" />
    <img src="https://github.com/walnuts1018/infra/actions/workflows/ci.yaml/badge.svg" alt="k8s CI" />
    <a href="https://walnuts.dev" alt="Walnuts.dev">
        <img alt="Walnuts.dev Status" src="https://img.shields.io/website?url=https%3A%2F%2Fwalnuts.dev&label=Walnuts.dev">
    </a>
</p>

# Infra

walnuts.dev を支える技術

Walnuts 家の自宅サーバ全般のリポジトリです。

## Kubernetes Manifests

- [README](https://github.com/walnuts1018/infra/tree/main/k8s#readme)

### YAML

このリポジトリでは MCL で Kubernetes マニフェストを管理しています。
`mise run snapshot` で、Helm を含む各アプリの YAML を `k8s/snapshots/` に出力できます。
Talos の初期構築用 YAML は `mise run snapshot:bootstrap` で `k8s/bootstrap-manifests/` に出力します。
main への反映後、CI が [snapshot ブランチの同じ場所](https://github.com/walnuts1018/infra/tree/snapshot/k8s/bootstrap-manifests) に公開します。


## Renovate

- [renovate.json](./renovate.json5)

![Alt](https://repobeats.axiom.co/api/embed/dd585ab5402819b2c5e92a25cbd4dc2304035170.svg "Repobeats analytics image")
