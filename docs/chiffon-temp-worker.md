# `cake`停止中の一時GCP Worker(`chiffon`)運用および撤去手順

`kurumi`クラスタのcontrol-planeノード`cake`(`192.168.0.25`、48GB RAM)が物理障害で停止し、2027年1月4日昼まで現地復旧できないため、暫定対応としてGCP上にステートレス計算・メモリ逃がし専用の一時Workerノード`chiffon`を1台追加しました。
このドキュメントは、追加した構成の概要、確認結果、および`cake`復旧後の撤去手順をまとめたものです。

## 構成概要

- GCPプロジェクトは`walnuts-kurumi-temp`(東京リージョン`asia-northeast1-b`)です。撤去時はプロジェクトごと削除します。
- 予算アラートとして`walnuts-kurumi-temp-budget`(¥18,000、閾値50%/80%/100%)を設定しています。
- マシンタイプは`n2-highmem-8`(8 vCPU / 64GB RAM、`avx`、`avx2`、`avx512f`、`fma`対応)です。
- ブートディスクは`pd-balanced` 80GBです。データ用ディスクは接続していません。
- Network Service Tierは`STANDARD`を指定し、静的IPv4アドレス`35.213.10.110`(`chiffon-ip`)を割り当てています。
- VPCは`kurumi-temp-vpc`、サブネットは`kurumi-temp-subnet`(`10.240.0.0/24`)です。
- GCP Firewall(`allow-wireguard-from-vanilla`)は、`vanilla`の固定IP(`111.100.165.117/32`)からのUDP 51820のみを許可しています。Talos API(50000)やSSHは外部公開していません。
- OSはTalos Image Factoryの公式`v1.14.8`イメージ(`gcp-amd64.raw.tar.gz`)からインポートしたカスタムイメージ`talos-v1-14-8-gcp-amd64`を使用しています。一時GCSバケット`walnuts-kurumi-temp-images`はインポート完了後に削除済みです。
- VMは`--can-ip-forward`、`--no-service-account`、`--no-scopes`で起動しています。

## ネットワーク構成

`vanilla`(VyOS)と`chiffon`(Talos)の間で直接WireGuard(`wg0`)を終端しています。

- MTUは`vanilla`の`tun0`(MTU 1460)を考慮し、双方とも`1380`に設定しています。
- IPv4のトンネルアドレスは`vanilla`側が`192.168.199.1/30`、`chiffon`側が`192.168.199.2/30`です。
- IPv6のトンネルアドレスは`vanilla`側が`fd7e:bc2d:5f4a:199::1/64`、`chiffon`側が`fd7e:bc2d:5f4a:199::2/64`です。
- `chiffon`のPodCIDRは`10.244.4.0/24`および`fd7e:bc2d:5f4a:1104::/64`です。
- `vanilla`の静的ルートで、`chiffon`向け(`10.244.4.0/24` → `192.168.199.2`、`fd7e:bc2d:5f4a:1104::/64` → `fd7e:bc2d:5f4a:199::2`)に加え、自宅生存ノード向け(`lemon`: `10.244.0.0/24` / `fd7e:bc2d:5f4a:1100::/64`、`hotate`: `10.244.2.0/24` / `fd7e:bc2d:5f4a:1102::/64`、`rusk`: `10.244.3.0/24` / `fd7e:bc2d:5f4a:1103::/64`)のIPv4/IPv6静的ルートを設定しています。これにより、L2隣接外の`chiffon`と自宅ノード上のPod間で双方向ルーティングが成立します。
- `vanilla`のWireGuard peer `chiffon`の`allowed-ips`は`192.168.199.2/32`、`fd7e:bc2d:5f4a:199::2/128`、`10.244.4.0/24`、`fd7e:bc2d:5f4a:1104::/64`に絞っています。
- WireGuardの秘密鍵やTalos machine secretsなどの機密情報はリポジトリへ保存していません。

## 役割分離と除外設定

- `chiffon`はWorkerのみであり、control-planeおよびetcdには参加させていません。etcdは`hotate`と`lemon`の2/3で稼働しています。
- `chiffon`には`walnuts.dev/cloud-temp: "true"`および`walnuts.dev/host-firewall: "enabled"`ラベルを付与しています。
- `CiliumBGPClusterConfig`(`server-vlan`)の`nodeSelector`に`walnuts.dev/cloud-temp NotIn ["true"]`を追加し、`chiffon`からLoadBalancerIPをBGP広告させない構成にしています。
- Piraeusの`piraeus-local-ssd`は`allowedTopologies`が既存ノード限定のため、`chiffon`へはスケジュールされません。
- Longhornについては、`chiffon`にストレージ拡張(`iscsi-tools`等)を入れていないため`longhorn-manager`が`CrashLoopBackOff`となり、`nodes.longhorn.io`に登録されません。レプリカはGCP側へ同期されません。
- 単一レプリカで`cake`に固定されているワークロード(`ipv6-prefix-operator`等)や`piraeus-local-ssd`依存のワークロードは、`cake`復旧までそのままにします。

## リポジトリの変更ファイル

`terraform/modules/talos/`と既存の`cake`定義は変更していません。

- `network/vanilla/config.boot.tpl`
  - `wg0`インターフェース、`KURUMI-NODES` / `KURUMI-NODES-V6`への追加、Firewall許可ルール(`input` 170/171、`ipv6 input` 120、`forward` 270/271/272、`ipv6 forward` 105/106)、DNS `allow-from`、PodCIDR静的ルートを追加しています。
- `terraform/stacks/talos-kurumi/patches/firewall.yaml`
  - `kubernetes-api`、`node-services`、`cilium-health`、`hubble-peer`の`ingress`に`192.168.199.2/32`と`fd7e:bc2d:5f4a:199::2/128`を追加しています。
  - `trustd`(TCP 50001)のみを許可する`chiffon-trustd`ルールを追加し、etcd(2379-2380)、`piraeus`、`longhorn-tcp`には追加していません。
  - 適用時はオフラインの`cake`を除外し、`hotate`、`lemon`、`rusk`のみに再起動なしで段階適用済みです。
- `k8s/apps/kubelet-csr-approver/kurumi.yaml`
  - `providerRegex`に`chiffon`を追加し、`providerIpPrefixes`に`192.168.199.2/32`と`fd7e:bc2d:5f4a:199::2/128`を追加しています。
- `k8s/apps/cilium-ipaddress/app.mcl`
  - `CiliumBGPClusterConfig`(`server-vlan`)に`walnuts.dev/cloud-temp NotIn ["true"]`を追加しています。
  - `talos-host-ingress`の未参加ノード向け`fromCIDR`に`192.168.199.1/32`、`fd7e:bc2d:5f4a:199::1/128`、`192.168.199.2/32`、`fd7e:bc2d:5f4a:199::2/128`を追加しています。

なお、暫定対応中もArgoCDの`selfHeal`による上書きを避けるため、クラスタ上に一時ポリシー`CiliumClusterwideNetworkPolicy/chiffon-temp-host-ingress`を直接作成しています。

## 構築時の確認結果

すべての疎通検証を完了しています。

- `chiffon`は`Ready`で、`cilium-c8xkz`は`1/1 Running`(`cilium-dbg status --brief`が`OK`)です。
- `vanilla`と`chiffon`間のIPv4/IPv6 pingは0%ロス、RTT約7.5msです。
- `chiffon`上のPodから`kubernetes.default.svc.cluster.local`(`10.96.0.1`)および`github.com`の名前解決に成功しました。
- `chiffon`上のPodから`lemon`上のCoreDNS PodへのIPv4 ping(`10.244.0.184`)およびIPv6 ping(`fd7e:bc2d:5f4a:1100::9ced`)はいずれも0%ロス、RTT約9msです。
- `hotate`から`chiffon`上のPod(`10.244.4.14:9633`)へ疎通しました。
- `lemon`のメモリ使用率は85%(12153Mi)から74%(10654Mi)へ低下しました。
- `network/vanilla/config.boot.tpl`の`wg0`秘密鍵は1Password(`Network/vanilla/wg_chiffon_private_key`)へ登録済みです。

## `cake`復旧後の撤去手順

`cake`の復帰とetcd 3/3の安定稼働を確認した後に、次の順で撤去します。

1. `chiffon`をスケジュール停止してワークロードを退避し、ノードと一時Ciliumポリシーを削除します。
   ```sh
   kubectl cordon chiffon
   kubectl drain chiffon --ignore-daemonsets --delete-emptydir-data --timeout=300s
   kubectl delete node chiffon
   kubectl delete ciliumclusterwidenetworkpolicy chiffon-temp-host-ingress
   ```
2. GCPプロジェクトごと削除し、全リソースと課金を停止します。
   ```sh
   gcloud projects delete walnuts-kurumi-temp
   ```
   削除後、必要に応じてGCPコンソールで予算アラート`walnuts-kurumi-temp-budget`を削除します。
3. `vanilla`実機でWireGuard・Firewall・DNS・静的ルート設定を削除して保存します。
   ```sh
   # vbashのconfigureモード内で実行
   delete interfaces wireguard wg0
   delete firewall group address-group KURUMI-NODES address '192.168.199.2'
   delete firewall group ipv6-address-group KURUMI-NODES-V6 address 'fd7e:bc2d:5f4a:199::2'
   delete firewall ipv4 input filter rule 170
   delete firewall ipv4 input filter rule 171
   delete firewall ipv6 input filter rule 120
   delete firewall ipv4 forward filter rule 270
   delete firewall ipv4 forward filter rule 271
   delete firewall ipv4 forward filter rule 272
   delete firewall ipv6 forward filter rule 105
   delete firewall ipv6 forward filter rule 106
   delete service dns forwarding allow-from '192.168.199.0/30'
   delete service dns forwarding allow-from 'fd7e:bc2d:5f4a:199::/64'
   delete protocols static route 10.244.0.0/24
   delete protocols static route 10.244.2.0/24
   delete protocols static route 10.244.3.0/24
   delete protocols static route 10.244.4.0/24
   delete protocols static route6 fd7e:bc2d:5f4a:1100::/64
   delete protocols static route6 fd7e:bc2d:5f4a:1102::/64
   delete protocols static route6 fd7e:bc2d:5f4a:1103::/64
   delete protocols static route6 fd7e:bc2d:5f4a:1104::/64
   commit
   save
   ```
4. リバート用PRをマージして次の4ファイルの差分を元に戻します。
   - `network/vanilla/config.boot.tpl`
   - `terraform/stacks/talos-kurumi/patches/firewall.yaml`
   - `k8s/apps/kubelet-csr-approver/kurumi.yaml`
   - `k8s/apps/cilium-ipaddress/app.mcl`
5. 全4ノード(`cake`、`hotate`、`lemon`、`rusk`)へリバート後の`firewall.yaml`を再適用し、`chiffon-trustd`ルールも削除します。
6. `kubectl get nodes`、`kubectl top nodes`、`talosctl etcd status`、ArgoCDのSync状態を確認し、全ノードで異常がないことと課金が止まっていることを確認します。
