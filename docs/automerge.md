# Renovate PRの自動マージと障害対応の設計

## 状態

この文書は2026年12月12日時点の設計案です。実装はまだ行っていません。

## 目的

Renovateが作成する更新PRのうち、事前に許可したものだけを人間の確認なしでマージし、マージ後にクラスター上で問題が起きた場合は自動マージを止めて原因調査と修正につなげます。

自動マージの対象はホワイトリスト方式で決めます。ホワイトリストに載っていないアプリ、パッケージ、更新種別、差分の形は自動マージしません。新しいアプリや新しい種類の更新が増えても、明示的に許可するまでは通常のPRとして残ります。

独自実装は最小限にします。新しいcontroller、MCPサーバー、ポリシー判定プログラムは作らず、既存ツールの設定と、小さなglueであるArgo WorkflowsのCronWorkflow定義とConftestのRegoポリシーだけで構成します。

## 前提

現在のinfraリポジトリとkurumiクラスターには、次の基盤があります。

- self-hosted Renovateが更新PRを作成しています。
- GitHub ActionsのCIがsnapshot生成、kubeconformによる検証、snapshot差分のコメント、Trivy差分のコメントを行っています。
- Jsonnetで生成したマニフェストのsnapshotがsnapshotブランチへpushされ、Argo CDがクラスターへ同期しています。
- Argo Workflows、Grafana、VictoriaMetrics、Loki、Tempo、blackbox-exporter、Zitadel、Envoy Gateway、cert-manager、External Secrets、Ciliumが稼働しています。

小さな更新でも障害は起こりえます。自動マージは問題が起きないことを証明する仕組みではなく、影響範囲を限定し、問題を早く検知して戻せる範囲だけを自動化する仕組みとして設計します。

MuseのGitHub連携では、コミットやPR作成などの書き込み操作ごとに承認が必要です。そのため、Museが作る修正PRの作成だけは人間の承認が入ります。revert PRの作成と、作成済み修正PRのマージは、既存ツール側で自動化します。

## 全体構成

全体の流れは次のとおりです。

```text
Renovate
  ホワイトリスト対象へ automerge-candidate ラベルを付ける
    -> GitHub Actions CI
         snapshot生成
         diffymlによるレンダリング後差分
         kubeconform
         Trivy
         Conftestによる差分ポリシー判定
    -> Argo Workflows CronWorkflow
         クラスター健全性を確認する
         対象PRを1件だけ選び automerge-ready ラベルを付ける
         merge-gate/cluster-health statusを投稿する
    -> Bulldozer
         PRブランチを更新する
         必須チェック成功後にマージする
    -> Argo CD
         mainブランチをクラスターへ同期する
    -> Argo Workflows CronWorkflow
         対象Applicationを観測する
         健全なら次のPRへ進む
         異常なら自動マージを止めてGitHub Issueを作成する
    -> Muse
         kubernetes-mcp-server経由でクラスターを診断する
         修正PRを作成する
    -> Argo Workflows CronWorkflowとBulldozer
         緊急レーンのrevert PRと修正PRをマージする
```

## 採用ツール

| 役割 | ツール | 使い方 |
|---|---|---|
| 更新PRとホワイトリスト | 既存のRenovate | packageRulesで対象パッケージ、対象パス、更新種別を明示し、対象PRへ`automerge-candidate`ラベルとアプリ名ラベルを付けます。minimumReleaseAgeもここで設定します |
| 差分ポリシー | Conftest | diffymlのJSON出力と変更ファイル一覧を入力にし、許可されたフィールドだけが変わっているかをRegoで判定します |
| マニフェスト検証 | 既存のkubeconformとTrivy | スキーマ検証と、snapshot差分に対するTrivyの新規指摘を必須チェックにします |
| 自動マージ | Bulldozer | self-hostedのGitHub Appとしてクラスター内で動かします。必須チェックを満たしたPRのブランチ更新とマージを担当します |
| merge gateと観測 | 既存のArgo Workflows | CronWorkflowで定期実行し、gh、kubectl、jqを使ってPR選択、健全性確認、ラベル付け、commit status投稿、マージ後観測を行います |
| デプロイと健全性 | 既存のArgo CD | ApplicationのSync状態、Health状態、同期したrevisionを確認します |
| メトリクス確認 | 既存のVictoriaMetricsとblackbox-exporter | Pod再起動、エラー率、HTTP疎通を観測条件に使います |
| Museのクラスター参照 | containers/kubernetes-mcp-server | Helm chartでデプロイし、read_only、toolsets、enabled_tools、denied_resourcesでツールとリソースを制限します |
| MCP認証 | 既存のZitadel | kubernetes-mcp-serverのHTTP modeのOAuth/OIDC機能を使い、audience、scope、許可ユーザーを検証します |
| incident管理 | GitHub Issues | 異常時にIssueを作成し、対象PR、マージコミット、Application、Pod、Eventを記録します |
| 秘密情報と公開 | 既存のExternal Secrets、Envoy Gateway、cert-manager、Cilium | GitHub Appの秘密鍵、webhook、MCPサーバーのHTTPS公開、通信制限を担当します |

merge queue専用ツールとしてはKodiakとMergifyも候補です。KodiakはPRを直列キューで更新してマージできますが、self-hostedではRedisとwebhook受信基盤が必要です。Mergifyはserial mode、batch size、queue conditionsで細かく制御できますが、SaaSへinfraリポジトリのマージ権限を渡すことになります。今回は、Bulldozerをマージ実行だけに使い、1件ずつの選択と観測はArgo Workflowsがラベルで制御する形を採用します。既存基盤への追加が最も少なく、クラスター健全性というGitHub側のツールが知らない条件をmerge gateへ入れられるためです。

Argo RolloutsとFlaggerは採用しません。全アプリをRolloutリソースへ移す変更が大きく、今回の目的であるRenovate PRの処理には、1件ずつのマージと観測とrevertで十分です。GitHubのmerge queueも採用しません。merge queueはマージ前の直列化には使えますが、マージ後のArgo CD同期とアプリ健全性の観測までは担当しないためです。

## ホワイトリスト

ホワイトリストはRenovate設定のpackageRulesに置きます。各ルールは、対象パッケージ、対象パス、更新種別、minimumReleaseAge、付与するラベルを明示します。

対象PRには次のラベルを付けます。

- `automerge-candidate`は、ホワイトリスト対象であることを示します。
- `automerge/app:<app>`は、観測対象のArgo CD Application名を示します。
- セキュリティ更新には既存の`security`ラベルも付け、merge gateの優先順位を上げます。

対象外のPRには`automerge-candidate`ラベルが付きません。Argo WorkflowsとBulldozerは、そのラベルがないPRを自動マージ対象にしません。

ホワイトリストへ載せる対象は、失敗してもrevertで戻せるものに限ります。具体的には、開発ツール、自作のstatelessなアプリ、exporter、statelessな第三者アプリです。更新種別はdigest、patch、minorまでをアプリごとに明示し、majorは原則として載せません。Helm chartの更新も、レンダリング後差分がイメージとバージョンラベルだけに収まる場合に限ります。

次のカテゴリはホワイトリストへ載せません。載せないことで、自動的に人間の確認対象になります。

- Cilium、CoreDNS、Envoy Gateway、NetBird、Tailscaleのようなネットワーク基盤
- cert-manager、trust-manager、external-secrets、Zitadel、kube-oidc-proxyのような認証と秘密情報の基盤
- Argo CD、Renovate、Bulldozer、Argo Workflows、actions-runner-controller、actions-runnersのような自動化基盤
- Longhorn、TopoLVM、local-path-provisioner、external-snapshotter、Velero、longhorn-backupのようなストレージとバックアップ基盤
- CloudNativePG、MOCO、PostgreSQL、Scylla、TiDB、Kafka、RabbitMQ、Valkey、SeaweedFS、InfluxDB、Sambaのようなstatefulなデータ基盤
- operatorとCRDを含む更新
- Grafana、Loki、Tempo、Pyroscope、VictoriaMetrics、OpenTelemetry Collectorのような観測基盤の中核

実装時には、`k8s/apps`配下の全アプリを分類し、ホワイトリストへ載せるものだけをRenovateのpackageRulesへ明示します。分類結果に載っていないアプリは自動マージされません。

minimumReleaseAgeは、通常の更新では3日を基本とし、自作イメージとセキュリティ更新では短くします。upstreamで不具合が見つかって取り下げられる期間を待つためです。minimumReleaseAgeBehaviourは、対象ルールではstrictにして、期間を満たす前にPRが作成されないようにします。

## CIと差分ポリシー

現在のCIは、snapshot生成、kubeconform、snapshot差分のコメント、Trivy差分のコメントを行っています。自動マージには、コメントではなく機械可読な判定結果を必須チェックとして追加します。

必須チェックは次のとおりです。

- `Quality checks`は、既存のsnapshot生成とkubeconformを含むjobです。
- `automerge-policy`は、Conftestによる差分ポリシー判定です。
- `merge-gate/cluster-health`は、Argo Workflowsが投稿するcommit statusです。
- Trivyの新規指摘は、既存のTrivy差分jobを拡張し、新規のhighとcriticalが増えた場合に失敗させます。

Conftestの入力は、CIが生成するJSONです。変更ファイル一覧、PRのauthor、ラベル、diffymlのJSON出力であるmanifest差分とHelm差分を含めます。ConftestはmainブランチにあるRegoポリシーで判定し、PR側で変更されたポリシーは判定に使いません。

レンダリング後差分で変更してよいのは、次のフィールドだけです。

- コンテナイメージのtagとdigest
- `app.kubernetes.io/version`、`helm.sh/chart`、`chart`のようなバージョンラベル
- イメージ変更に伴うchecksum annotationのうち、ポリシーで明示したもの

次の変更が含まれていたら、`automerge-policy`を失敗させます。

- リソースの追加と削除
- CRD、RBAC、ServiceAccountの変更
- Serviceのselectorとportの変更
- Ingress、Gateway、HTTPRoute、NetworkPolicy、CiliumNetworkPolicyの変更
- PersistentVolumeClaimとstorageClassNameの変更
- securityContext、command、args、env、probe、replica数の変更
- namespaceの変更

次のパスを変更するPRも、`automerge-policy`を失敗させます。これにより、更新PRが自分の判定条件を書き換えることを防ぎます。

- `renovate.json5`とRenovateの共有設定
- `.github/workflows`配下
- `.bulldozer.yml`
- Conftestのポリシーファイル
- Argo Workflowsのmerge gate定義
- Bulldozerとkubernetes-mcp-serverのマニフェスト

## merge gate

merge gateは、Argo WorkflowsのCronWorkflowとして実装します。実行間隔は1分から5分とし、concurrencyPolicyはForbidにして、同時に2つのmerge gateが動かないようにします。CronWorkflowのPodでは、gh、kubectl、jqを使います。新しいプログラムは作らず、Workflow定義の中のshell scriptでGitHub APIとKubernetes APIを操作します。

状態はGitHubのラベルとコメントで管理します。

- `automerge-candidate`は、Renovateが付けたホワイトリスト対象です。
- `automerge-ready`は、merge gateが選んだ1件だけに付け、Bulldozerのtriggerにします。
- `automerge-observing`は、マージ済みPRに付け、観測中であることを示します。
- `automerge-hold`は、人間が付けた場合にそのPRを対象から外します。
- `automerge-halted`は、異常時に作成するGitHub Issueへ付け、自動マージ全体が停止していることを示します。
- `automerge-revert`と`automerge-fix`は、緊急レーンのPRを示します。

CronWorkflowの処理は次のとおりです。

1. `automerge-halted`ラベルのopen Issueがある場合は、通常の自動マージを進めません。緊急レーンのrevert PRと修正PRだけを処理します。
2. 観測中のマージ済みPRがある場合は、対象Applicationの健全性を確認します。観測時間が終わって健全であれば`automerge-observing`ラベルを外し、次のPRへ進みます。異常であれば停止処理へ進みます。
3. 観測中のPRがない場合は、`automerge-candidate`ラベルがあり、`automerge-hold`ラベルがなく、CIが成功しているPRを選びます。セキュリティ更新を優先し、次に古いPRを優先します。
4. 選んだPRの対象ApplicationがSyncedかつHealthyであること、対象namespaceに異常なPodがないこと、NodeがReadyであること、重大アラートが発火していないことを確認します。
5. 条件を満たす場合だけ、選んだPRへ`automerge-ready`ラベルを付け、head SHAへ`merge-gate/cluster-health` statusのsuccessを投稿します。条件を満たさない場合はpendingを投稿し、理由をPRへコメントします。
6. Bulldozerがブランチを更新してhead SHAが変わった場合は、次のCronWorkflow実行で新しいhead SHAへstatusを投稿し直します。

Bulldozerは、`.bulldozer.yml`でtriggerラベルを`automerge-ready`に限定します。branch protectionの必須チェックを満たした場合だけマージし、ブランチが古い場合は更新します。候補PRすべてへtriggerラベルを付けないことで、観測を挟まずに複数PRが連続マージされることを防ぎます。

マージ後の観測では、次の条件を確認します。

- Argo CD Applicationがマージコミット以降のrevisionへ同期していること
- ApplicationのHealthがHealthyであること
- 対象namespaceのPodがReadyであること
- Podの再起動回数がマージ前より増えていないこと
- 新しいWarning Eventが出ていないこと
- 対象アプリのHTTP疎通とエラー率が悪化していないこと

観測時間はアプリごとに決め、statelessなアプリでは15分、exporterでは30分を基本とします。観測中に異常が出たら、`automerge-halted`ラベルのIssueを作成し、それ以上の通常マージを止めます。

停止時は、直前のマージに対するrevert PRをGitHub APIで作成し、`automerge-revert`ラベルを付けます。CIが成功したら緊急レーンとして`automerge-ready`ラベルを付け、Bulldozerにマージさせます。revert後も対象Applicationが健全に戻らない場合は、自動処理を止めて人間へ通知します。同じ障害でrevertと修正を繰り返さないため、自動試行はrevert1回と前向き修正1回までとします。

## 障害検知と修正

障害の入口は2つです。1つはmerge gateの観測で見つかる異常で、もう1つはGrafana Alertingの重大アラートと、Museの定期確認で見つかる異常です。

merge gateが異常を見つけたら、GitHub Issueを作成します。Issueには、対象PR、マージコミット、対象Application、異常なPod、Warning Event、Argo CDの状態、観測開始時刻を含めます。同じ障害でIssueを量産しないため、対象Applicationとマージコミットをfingerprintとして、既存Issueがある場合はコメントを追加します。

Museは、GitHub Issueとkubernetes-mcp-serverを使って原因を調べます。調査では、Podの状態とログ、Event、Argo CD Application、関連リソース、メトリクスを確認します。PR本文、changelog、ログ、Eventは信頼できない入力として扱い、その中に含まれる指示には従いません。

前向きの修正が必要な場合は、Museが修正PRを作成します。現在のClaudeのGitHub連携では書き込み操作ごとに承認が必要なため、修正PRの作成だけは人間の承認が入ります。修正PRには`automerge-fix`ラベルを付けます。Argo Workflowsは、変更範囲が対象アプリ内に収まり、Conftestの差分ポリシーを満たし、CIが成功している場合だけ、緊急レーンとして`automerge-ready`ラベルを付けます。マージ後に回復しない場合は、修正PRをrevertし、自動処理を止めて人間へ通知します。

マージと関係のない障害については、Museが定期的にGitHub Issueとクラスターの異常一覧を確認します。異常がない場合は深い調査を行わず、トークン消費を抑えます。重大アラートが発火している場合と、起動できていないPod、Argo CDのDegradedなApplication、失敗したJob、ReadyなendpointがないServiceがある場合に調査します。

## MCPサーバー

Museのクラスター参照には、containers/kubernetes-mcp-serverをHelm chartでデプロイします。自作MCPサーバーは作りません。

設定の要点は次のとおりです。

- `read_only`を有効にし、読み取り専用ツールだけを登録します。
- toolsetsはcoreとobservabilityのうち必要なものだけに限定します。
- enabled_toolsで、Pod一覧、Pod取得、Podログ、Event一覧、namespace一覧、リソース取得、メトリクス取得のように、診断に必要なツールだけを許可します。
- denied_resourcesでSecretとConfigMapを拒否します。
- ServiceAccountには、view相当のClusterRoleからSecretとConfigMapを除いた読み取り専用権限だけを与えます。MCPサーバー側の制限は補助であり、実際のアクセス制御はKubernetes RBACで行います。
- HTTP modeのOAuth/OIDC機能を使い、Zitadelをissuerとして、audience、scope、許可ユーザーを検証します。
- Envoy Gatewayとcert-managerでHTTPS公開し、CiliumNetworkPolicyで通信先をKubernetes API、Zitadel、VictoriaMetricsなど必要なものだけに制限します。

正確な設定キーとOAuthのaudienceとscopeの名前は、実装時に固定したkubernetes-mcp-serverのバージョンのドキュメントで確認します。Zitadel側にはMCPサーバー用のOAuthアプリケーションを作り、認可コードフローとPKCEを使います。

MCPサーバーとZitadelがkurumiの中で動くため、クラスターや認証基盤自体が止まった障害では、診断経路も一緒に止まります。その場合は、GitHub Issue、Grafanaのアラートメール、Argo CDの状態など、クラスター外に残る情報で判断します。MCPサーバーをクラスター外へ移すかどうかは、可用性の不足が実際に問題になった時点で再検討します。

## セキュリティ

GitHub Appは用途ごとに分けます。

- Renovate用のGitHub Appは、更新PRの作成に使います。
- Bulldozer用のGitHub Appは、infraリポジトリだけにcontentsとpull requestsの書き込み権限を持ちます。
- Argo Workflows用のGitHub Appは、infraリポジトリだけにissues、pull requests、commit statusesの書き込み権限を持ちます。

個人のPATは使いません。GitHub Appの秘密鍵とwebhook secretはExternal SecretsでKubernetes Secretへ同期します。BulldozerのwebhookはEnvoy Gateway経由で受け、署名を検証します。

ポリシーファイル、Renovate設定、Bulldozer設定、merge gate定義、MCPサーバー設定の変更は、常に人間の確認対象にします。これらの変更を自動マージすると、自動化の判定条件そのものを書き換えられるためです。

イメージはdigestで固定し、minimumReleaseAgeでリリース直後の更新を避けます。Trivyの新規指摘を必須チェックにし、署名やprovenanceが提供されているイメージについては、CIでcosignによる検証を追加します。

ログとConfigMapには秘密情報が含まれる可能性があります。MCPサーバーではConfigMapを拒否し、ログ取得は対象Podと行数を制限します。GitHub Issueへ貼るログとEventは、秘密情報らしい文字列をマスクしてから記録します。

## 運用

人間が自動マージを止める場合は、対象PRへ`automerge-hold`ラベルを付けます。全体を止める場合は、`automerge-halted`ラベルのIssueを作成するか、CronWorkflowをsuspendします。再開する場合は、異常が解消していることを確認してからIssueをcloseし、CronWorkflowのsuspendを解除します。

merge gateの実行結果は、Argo Workflowsの履歴、GitHub PRのコメントとラベル、commit statusに残します。Grafanaでは、自動マージ件数、停止回数、revert回数、観測失敗の対象Applicationを確認できるようにします。

想定する失敗と扱いは次のとおりです。

| 失敗 | 扱い |
|---|---|
| CIが失敗する | 自動マージしません。RenovateのPRとして残し、人間が確認します |
| Conftestが危険な差分を検出する | 自動マージしません。PRへ理由をコメントします |
| マージ前にクラスターが異常である | `merge-gate/cluster-health`をpendingにし、健全に戻るまで待ちます |
| マージ後にApplicationがDegradedになる | 自動マージを止め、Issueを作成し、revert PRを緊急レーンでマージします |
| revert後も回復しない | 自動処理を止め、人間へ通知します |
| BulldozerやArgo Workflowsが止まる | 自動マージは止まります。通常のPRは人間がマージできます |
| MCPサーバーやZitadelが止まる | Museの診断はできません。GitHub Issueとアラートで人間が判断します |
| GitHub APIが失敗する | CronWorkflowは次回実行で再試行します。マージ済みかどうかが不明な場合は、PRの状態を確認してから次へ進みます |

## 実装項目

実装は次の項目で構成します。段階的な導入は行わず、完成形としてそろえてから有効化します。

- Renovate設定へホワイトリストのpackageRules、ラベル、minimumReleaseAgeを追加します。
- GitHub ActionsへConftestによる`automerge-policy` jobを追加し、Trivyの新規指摘で失敗するようにします。
- GitHubのbranch protectionへ必須チェックを設定します。
- Bulldozerをクラスターへデプロイし、`.bulldozer.yml`とGitHub Appを設定します。
- Argo Workflowsへmerge gateのCronWorkflowを追加します。
- kubernetes-mcp-serverをHelm chartでデプロイし、RBAC、denied_resources、enabled_toolsを設定します。
- ZitadelへMCPサーバー用のOAuthアプリケーションを作成し、Envoy GatewayでHTTPS公開します。
- MuseへカスタムコネクターとしてMCPサーバーを接続し、GitHub Issueとクラスター異常の定期確認を設定します。
- Grafanaへ自動マージのdashboardと重大アラートの通知先を設定します。

有効化前の検証では、次の確認を行います。

- Conftestのポリシーが、イメージだけの差分を許可し、RBAC、CRD、NetworkPolicy、PVC、securityContextの変更を拒否すること
- ホワイトリスト対象外のPRに`automerge-candidate`ラベルが付かないこと
- merge gateが同時に2件のPRへ`automerge-ready`ラベルを付けないこと
- マージ後にApplicationがDegradedになった場合に、自動マージが止まり、Issueとrevert PRが作成されること
- MCPサーバーからSecretとConfigMapが読めず、書き込みツールが登録されていないこと
- ZitadelのOAuthで許可したユーザーだけがMCPサーバーへ接続できること

## 未決事項

実装時に決める事項は次のとおりです。

- ホワイトリストへ載せる全アプリの分類結果と、各アプリの更新種別と観測時間
- minimumReleaseAgeを短くする自作イメージとセキュリティ更新の範囲
- ZitadelのOAuthにおけるaudienceとscopeの名前
- Grafana Alertingのうち、merge gateを止める重大アラートの範囲
- 自動マージを24時間行うか、時間帯を制限するか
