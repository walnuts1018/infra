# クラスタとノードの構成

`kurumi`、`biscuit`、`berry`の3クラスタおよび所属ノードのハードウェア、OS、ストレージ、ネットワーク、Kubernetes上の構成をまとめたドキュメントです。
バージョンや空き容量など、運用中に変動する値は記載していません。

## クラスタ一覧

| クラスタ | 用途/種別 | ノード数 | ランタイム | CNI | APIエンドポイント | Pod CIDR(IPv4/IPv6) | Service CIDR(IPv4/IPv6) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `kurumi` | Talos Linux(4ノード、主要ワークロード稼働) | 4 | containerd | Cilium | `https://192.168.13.1:6443` | `10.244.0.0/16`, `fd7e:bc2d:5f4a:1100::/56` | `10.96.0.0/12`, `fd7e:bc2d:5f4a:1200::/112` |
| `biscuit` | Talos Linux(シングルノード、バックアップ用SeaweedFS稼働) | 1 | containerd | Cilium | `https://192.168.120.15:6443` | `10.245.0.0/16`, `fd7e:bc2d:5f4a:2100::/56` | `10.112.0.0/16`, `fd7e:bc2d:5f4a:2200::/112` |
| `berry` | k3s(NixOS、管理系/Argo CD principal稼働) | 1 | containerd | Flannel | `https://192.168.110.14:6443` | `10.246.0.0/16`, `fd7e:bc2d:5f4a:3100::/56` | `10.113.0.0/16`, `fd7e:bc2d:5f4a:3200::/112` |

`kurumi`のAPIエンドポイント(`192.168.13.1:6443`)は`kube-vip`の静的PodとBGP(AS `65011`、ピア`192.168.0.1`/AS `65001`、multihop)で構成されています。
各control-planeノードは`bgp-api`ダミーインターフェース(`cake`は`192.168.13.25/32`、`hotate`は`192.168.13.26/32`、`lemon`は`192.168.13.19/32`)をBGP Router IDおよび送信元IPとして使用します。

## ノード概要

| クラスタ | ノード | 役割 | 機種/マザーボード | CPU | メモリ | ストレージ概要 | OS | IPv4 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `kurumi` | `cake` | control-plane | ASRock B660M Phantom Gaming 4 | Intel Core i5-12400F(6C/12T) | 48GB DDR4 | NVMe 1TB(OS・Longhorn)、NVMe 512GB(Piraeus `ssd`)、SATA SSD 1TB(Longhorn) | Talos Linux | `192.168.0.25` |
| `kurumi` | `hotate` | control-plane | Trigkey Green G4 | Intel N100(4C/4T) | 32GB DDR4 | NVMe 1TB(OS・Longhorn・Piraeus `ssd`) | Talos Linux | `192.168.0.26` |
| `kurumi` | `lemon` | control-plane | Lenovo IdeaPad 5 15ITL05(82FG) | Intel Core i7-1165G7(4C/8T) | 16GB DDR4 | NVMe 512GB(OS・Longhorn・Piraeus `ssd`) | Talos Linux | `192.168.0.19` |
| `kurumi` | `rusk` | worker | HP ProLiant DL120 Gen9 | Intel Xeon E5-2650 v3(10C/20T) | 32GB DDR4 | SATA SSD 120GB(OS)、HDD 500GB×2(Piraeus `hdd`) | Talos Linux | `192.168.0.101` |
| `biscuit` | `eclair` | control-plane | Dell OptiPlex 790 | Intel Core i5-2500(4C/4T) | 8GB DDR3 | SATA SSD 240GB(OS・SeaweedFS meta)、SATA HDD 1TB(SeaweedFS data) | Talos Linux | `192.168.120.15` |
| `berry` | `cheese` | control-plane | Raspberry Pi 4 Model B Rev 1.5 | ARM Cortex-A72(4C/4T) | 4GB | USB接続SATA SSD 240GB(OS・k3s) | NixOS(aarch64) | `192.168.110.14` |

`kurumi`には一時的なGCEワーカー(`chiffon`、WireGuard `192.168.199.2`、`fd7e:bc2d:5f4a:199::2`)を接続するためのファイアウォールおよびCSR承認設定が含まれます。

## kurumiクラスタの共通設定

- OSはTalos Linux(x86_64)で、設定は[`terraform/stacks/talos-kurumi`](../terraform/stacks/talos-kurumi/)で管理しています。
- 共通拡張として`siderolabs/drbd`、`siderolabs/iscsi-tools`、`siderolabs/util-linux-tools`を導入しています。
- `KubeProxyConfig`は無効化し、Ciliumがkube-proxyを代替します。
- `KubePrismConfig`(ポート`7445`)、Host Firewall(`NetworkDefaultActionConfig`の`ingress: block`、ラベル`walnuts.dev/host-firewall=enabled`)、`FilesystemScrubConfig`(720時間間隔)が有効です。
- `kubelet`は`maxPods: 300`、`failSwapOn: false`、`memorySwap.swapBehavior: LimitedSwap`です。
- 全ノードに4GiBの`SwapVolumeConfig`(`swap`)を設定しています。
- control-planeノード(`cake`、`hotate`、`lemon`)はSecure Boot有効で、`STATE`、`ETCD`、`EPHEMERAL`、`CRI`、`swap`、および各ノードのLonghorn/PiraeusボリュームをTPM2とrecovery passphraseによるLUKS2で暗号化しています。

## kurumiクラスタのノード詳細

### cake

- 役割はcontrol-planeで、taintはありません。
- マザーボードはASRock B660M Phantom Gaming 4です。
- CPUは12th Gen Intel Core i5-12400F(6コア/12スレッド、VT-x対応、1 NUMAノード)です。
- GPUはNVIDIA GeForce GTX 1070(8GB、Pascal、Compute Capability 6.1)を搭載し、Talos拡張(`siderolabs/nonfree-kmod-nvidia-lts`、`siderolabs/nvidia-container-toolkit-lts`)によりKubernetes上で`nvidia.com/gpu: 1`として割り当て可能です。
- メモリは合計48GB(最大64GB、4スロット全使用)で、G.Skill F4-2666C19-8GNT 8GB×2とG.Skill F4-3200C16-16GIS 16GB×2の混在のためDDR4-2133 MT/sで動作しています。
- スワップは4GiB(`SwapVolumeConfig`、LUKS2暗号化)です。
- 物理ストレージ構成は次のとおりです。
  - KIOXIA-EXCERIA G2 SSD(1TB NVMe SSD、`eui.00000000000000008ce38e03008e89df`)をシステムディスクとして使用しています。`ETCD`(8GiB)、`CRI`(128GiB)、`EPHEMERAL`(48GiB)、`swap`(4GiB)、`UserVolume` `longhorn-nvme`(700GiB以上・拡張、xfs、`/var/mnt/longhorn-nvme`)に分割し、LUKS2で暗号化しています。
  - Silicon Motion SM2263EN/SM2263XT(512GB NVMe SSD、`nvme.126f-4e4a4d333538523031353432385037304758-353132474220535344-00000001`)を`RawVolume` `piraeus-ssd-slow`(450GiB以上・拡張、LUKS2暗号化)として使用しています。パーティションテーブルの変更や再インストールを避けるため名前は`piraeus-ssd-slow`のまま、Piraeusの`ssd`ストレージプールとして使用しています。
  - Crucial CT1000MX500SSD1(1TB SATA SSD、`naa.500a0751e625c7e6`)を`UserVolume` `longhorn`(xfs、`/var/mnt/longhorn`、LUKS2暗号化)として使用しています。
- ネットワークはオンボードのIntel Ethernet Connection(17) I219-V(`e1000e`、1GbE)を`LinkAliasConfig`で`server`として管理しています。固定IPv4は`192.168.0.25/24`、`bgp-api`ダミーインターフェースは`192.168.13.25/32`です。
- Kubernetes上の主な容量はCPU 12コア、`nvidia.com/gpu` 1、pods上限300です。
- 主なラベルは`node.longhorn.io/create-default-disk=config`、`storage.walnuts.dev/fast=true`、`topology.kubernetes.io/region=ap-japan-kansai`、`topology.kubernetes.io/zone=iwakura`、`topology.kubernetes.io/rack=rack1`、`walnuts.dev/host-firewall=enabled`です。

### hotate

- 役割はcontrol-planeで、taintはありません。
- 機種はTrigkey Green G4です。
- CPUはIntel Processor N100(4コア/4スレッド、VT-x対応、1 NUMAノード)です。
- GPUは内蔵のIntel Alder Lake-N UHD Graphicsです。
- メモリは合計32GB(最大64GB、2スロット中1スロット使用)で、DDR4-3200 MT/s SODIMMを1枚搭載しています。
- スワップは4GiB(`SwapVolumeConfig`、LUKS2暗号化)です。
- 物理ストレージはKIOXIA-EXCERIA PLUS G3 SSD(1TB NVMe SSD、`eui.00000000000000008ce38e0300b2ecea`)のみです。`ETCD`(8GiB)、`CRI`(96GiB)、`EPHEMERAL`(40GiB)、`swap`(4GiB)、`UserVolume` `longhorn`(448GiB、xfs、`/var/mnt/longhorn`)、`RawVolume` `piraeus-ssd`(300GiB以上・拡張)に分割し、LUKS2で暗号化しています。
- ネットワークは有線(Realtek RTL8111/8168/8211/8411、`r8169`、1GbE)を`LinkAliasConfig`で`server`として管理しています。無線(Intel CNVi Wi-Fi)は未使用です。固定IPv4は`192.168.0.26/24`、`bgp-api`ダミーインターフェースは`192.168.13.26/32`です。
- 主なラベルは`node.longhorn.io/create-default-disk=config`、`storage.walnuts.dev/fast=true`、`topology.kubernetes.io/region=ap-japan-kansai`、`topology.kubernetes.io/zone=iwakura`、`topology.kubernetes.io/rack=rack1`、`walnuts.dev/host-firewall=enabled`です。

### lemon

- 役割はcontrol-planeで、taintはありません。
- 機種はLenovo IdeaPad 5 15ITL05(型番82FG)です。
- CPUは11th Gen Intel Core i7-1165G7(4コア/8スレッド、VT-x対応、1 NUMAノード)です。
- GPUは内蔵のIntel TigerLake-LP GT2 Iris Xe Graphicsです。
- メモリは合計16GB(最大16GB、オンボード2チャネル)で、SK Hynix HMAA1GS6CJR6N-XN(DDR4-3200 MT/s)8GB×2です。
- スワップは4GiB(`SwapVolumeConfig`、LUKS2暗号化)です。
- Talos拡張として共通拡張に加え`siderolabs/intel-ucode`と`siderolabs/usb-modem-drivers`を導入し、カーネル引数`usbcore.autosuspend=-1`を設定しています。
- `SysfsConfig`によりTurbo Boostを無効化し、RAPL電力上限(constraint 0を15W、constraint 1を25W)と全CPUの`energy_performance_preference`を`balance_power`に設定しています。
- 物理ストレージはSamsung MZALQ512HALU-000L2(512GB NVMe SSD、`eui.002538a611b7054b`)のみです。`ETCD`(8GiB)、`CRI`(56GiB)、`EPHEMERAL`(24GiB)、`swap`(4GiB)、`UserVolume` `longhorn`(128GiB、xfs、`/var/mnt/longhorn`)、`RawVolume` `piraeus-ssd`(240GiB以上・拡張)に分割し、LUKS2で暗号化しています。
- ネットワークはUSB有線LANアダプタ(ASIX AX88179 Gigabit Ethernet)を`LinkAliasConfig`で`server`として管理しています。無線(Intel Wi-Fi 6 AX201)は未使用です。固定IPv4は`192.168.0.19/24`、`bgp-api`ダミーインターフェースは`192.168.13.19/32`です。
- 主なラベルは`node.longhorn.io/create-default-disk=config`、`storage.walnuts.dev/fast=true`、`walnuts.dev/host-firewall=enabled`です。

### rusk

- 役割はworkerで、taintはありません。
- 機種はHP ProLiant DL120 Gen9です。
- CPUはIntel Xeon E5-2650 v3(10コア/20スレッド、VT-x対応、1 NUMAノード)です。
- GPUはオンボードのMatrox MGA G200EHです。
- メモリは合計32GB(最大1TB、8スロット中4スロット使用)で、HP `752368-081` 8GB DDR4-2133 MT/sを`PROC 1 DIMM 1/3/6/8`に搭載しています。
- スワップは4GiB(`SwapVolumeConfig`)です。
- ストレージコントローラーはHP Smart Array P440(Slot 1、キャッシュ4.0GB)で、3本の物理ドライブがそれぞれFault Tolerance 0の独立したLogical Driveとして構成されています。
  - Logical Drive 1(Apacer AS340 120GB SATA SSD、`naa.600508b1001c135158ec5ba7ececcb97`、107372544000 bytes)をシステムディスクとして使用しています。`CRI`(48GiB)、`EPHEMERAL`(32GiB)、`swap`(4GiB)に分割しています。
  - Logical Drive 2(TOSHIBA MQ01ABF0 500GB SATA HDD、`naa.600508b1001ca894dd120771d9b6e015`、500074307584 bytes)を`RawVolume` `piraeus-hdd-0`(460GiB以上・拡張)として使用しています。
  - Logical Drive 3(WDC WD5000LPVX-1 500GB SATA HDD、`naa.600508b1001c4ca375fcb1531ed34434`、500074307584 bytes)を`RawVolume` `piraeus-hdd-1`(460GiB以上・拡張)として使用しています。
  - `piraeus-hdd-0`と`piraeus-hdd-1`をPiraeusの`hdd`ストレージプール(`piraeus-local-hdd` StorageClass)で使用しています。
- ネットワークはオンボードのBroadcom NetXtreme BCM5720×2と、PCIeのIntel I350×2です。1GbEポートを`LinkAliasConfig`で`server`として管理し、固定IPv4`192.168.0.101/24`が割り当てられています。
- Kubernetes上の主な容量はCPU 20コア、pods上限300です。
- 主なラベルは`storage.walnuts.dev/slow=true`、`walnuts.dev/host-firewall=enabled`です。

### kurumiのストレージ構成

- Longhornは`node.longhorn.io/create-default-disk=config`ラベルと`node.longhorn.io/default-disks-config`アノテーションでディスクを構成しています。
  - `cake`は`/var/mnt/longhorn`(`longhorn`、予約50GiB)と`/var/mnt/longhorn-nvme`(`longhorn-nvme`、予約50GiB)を登録しています。
  - `hotate`は`/var/mnt/longhorn`(`longhorn`、予約42GiB)を登録しています。
  - `lemon`は`/var/mnt/longhorn`(`longhorn`、予約20GiB)を登録しています。
  - `rusk`にはLonghornディスクを設定しておらず、スケジュール対象外です。
- Piraeus Datastore(LINSTOR)のストレージプールは次のとおりです。
  - `ssd`プールは`cake`(`/dev/mapper/luks2-r-piraeus-ssd-slow`)、`hotate`(`/dev/mapper/luks2-r-piraeus-ssd`)、`lemon`(`/dev/mapper/luks2-r-piraeus-ssd`)で構成されています。
  - `hdd`プールは`rusk`(`/dev/disk/by-partlabel/r-piraeus-hdd-0`、`/dev/disk/by-partlabel/r-piraeus-hdd-1`)で構成されています。
- 主なStorageClassは`longhorn`(default)、`longhorn-encrypted`、`longhorn-single`(samba PVC移行後に削除予定)、`longhorn-single-encrypted`(samba PVC移行後に削除予定)、`piraeus-local-ssd`(`cake`、`hotate`、`lemon`)、`piraeus-local-hdd`(`rusk`)です。

## biscuitクラスタのノード詳細

### eclair

- 役割はcontrol-planeで、taintは削除されており全ワークロードをスケジュール可能です。
- 機種はDell OptiPlex 790です。
- CPUはIntel Core i5-2500(4コア/4スレッド)です。
- GPUは内蔵のIntel 2nd Generation Core Processor Family Integrated Graphicsです。
- メモリは合計8GB(4スロット中2スロット使用)で、Samsung `M378B5273CH0-CH9` 4GB DDR3-1333 MT/sを2枚搭載しています。
- OSはTalos Linux(x86_64)で、設定は[`terraform/stacks/talos-biscuit`](../terraform/stacks/talos-biscuit/)で管理しています。
- 物理ストレージ構成は次のとおりです。
  - `sda`(ADATA SU650、240GB SATA SSD)はGPTで`EFI`(vfat)、`META`、`STATE`(xfs)、`ETCD`(xfs、8GiB)、`CRI`(xfs、48GiB)、`EPHEMERAL`(xfs、32GiB)、`u-seaweedfs-meta`(xfs、80GiB以上・拡張、`/var/mnt/seaweedfs-meta`)の7パーティションに分割しています。
  - `sdb`(WDC WD10EZEX-22MFCA0、1TB SATA HDD)をxfsで`/var/mnt/seaweedfs-data`にマウントしています。
- ネットワークは`eno1`(Intel 82579LM Gigabit Network Connection、`e1000e`、1GbE)で、固定アドレスは`192.168.120.15/24`と`fd7e:bc2d:5f4a:120::15/64`です。
- 主なラベルは`walnuts.dev/host-firewall=enabled`で、Talosの`NetworkRuleConfig`により必要なポート以外のingressをブロックしています。
- StorageClassは`biscuit-local`(`kubernetes.io/no-provisioner`、Retain、WaitForFirstConsumer)で、`seaweedfs/seaweedfs-data`(900Gi)と`seaweedfs/seaweedfs-meta`(80Gi)のPVがバインドされています。
- SeaweedFSは`kurumi`のバックアップ先(`192.168.16.10`、`fd7e:bc2d:5f4a:2300::10`、`biscuit-s3.local.walnuts.dev`)として稼働しています。

## berryクラスタのノード詳細

### cheese

- 役割はcontrol-planeで、taintはありません。
- 機種はRaspberry Pi 4 Model B Rev 1.5です。
- CPUはARM Cortex-A72(4コア/4スレッド)です。
- メモリは合計4GBです。
- スワップは無効です。
- OSはNixOS(aarch64)で、設定は[`nix/berry`](../nix/berry/)で管理しています。
- 物理ストレージはUSB接続の`sda`(ADATA SU650、240GB SATA SSD)のみです。`sda1`は`FIRMWARE`(vfat、`/boot/firmware`、`nofail,noauto`)、`sda2`は`NIXOS_SD`(ext4、`/`および`/nix/store`)です。
- ネットワークは有線`eth0`(`bcmgenet`、1GbE)と無線`wlan0`(`brcmfmac`、未使用)で、固定アドレスは`192.168.110.14/24`と`fd7e:bc2d:5f4a:110::14/64`です。
- `kubelet`の予約は`system-reserved=cpu=300m,memory=512Mi`、`kube-reserved=cpu=200m,memory=256Mi`です。
- `k3s`では`traefik`、`servicelb`、`metrics-server`、`local-storage`を無効化しており、StorageClassはありません。
- `nftables`とNixOSファイアウォールにより、SSH(`22`)、API(`6443`)、およびArgo CD principal等のNodePort(`30443`、`30444`、`30445`、`30446`)へのアクセス元IPを制限しています。
