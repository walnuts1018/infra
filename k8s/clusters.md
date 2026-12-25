# クラスタとノードの構成

`kurumi`、`biscuit`、`berry`の3クラスタおよび所属ノードのハードウェア、OS、ストレージ、ネットワーク、Kubernetes上の構成をまとめたドキュメントです。
バージョンや空き容量など、運用中に変動する値は記載していません。

## クラスタ一覧

| クラスタ | 用途/種別 | ノード数 | ランタイム | CNI | APIエンドポイント | Pod CIDR(IPv4/IPv6) | Service CIDR(IPv4/IPv6) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `kurumi` | kubeadm(Ubuntu) | 4 | CRI-O | Cilium | `https://192.168.0.17:16443` | `10.0.0.0/8`, `fd7e:bc2d:5f4a:1100::/56` | `10.96.0.0/12`, `fd7e:bc2d:5f4a:1200::/112` |
| `biscuit` | Talos Linux(シングルノード、バックアップ用SeaweedFS稼働) | 1 | containerd | Cilium | `https://192.168.120.15:6443` | `10.245.0.0/16`, `fd7e:bc2d:5f4a:2100::/56` | `10.112.0.0/16`, `fd7e:bc2d:5f4a:2200::/112` |
| `berry` | k3s(NixOS、管理系/Argo CD principal稼働) | 1 | containerd | Flannel | `https://192.168.110.14:6443` | `10.246.0.0/16`, `fd7e:bc2d:5f4a:3100::/56` | `10.113.0.0/16`, `fd7e:bc2d:5f4a:3200::/112` |

`kurumi`のAPIエンドポイント(`192.168.0.17:16443`)は`keepalived`のVIPと`nginx`のTCPプロキシで構成されています。
`keepalived`は`cake`が`MASTER`(priority 180、`enp0s31f6`)、`hotate`が`BACKUP`(priority 160、`enp1s0`)です。

## ノード概要

| クラスタ | ノード | 役割 | 機種/マザーボード | CPU | メモリ | ストレージ概要 | OS | IPv4 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `kurumi` | `cake` | control-plane | ASRock B660M Phantom Gaming 4 | Intel Core i5-12400F(6C/12T) | 48GB DDR4 | NVMe 512GB(OS)、NVMe 1TB(Longhorn)、SATA SSD 1TB(Longhorn) | Ubuntu 24.04 LTS | `192.168.0.25` |
| `kurumi` | `hotate` | control-plane | Trigkey Green G4 | Intel N100(4C/4T) | 32GB DDR4 | NVMe 1TB(OS・Longhorn共用) | Ubuntu 24.04 LTS | `192.168.0.26` |
| `kurumi` | `lemon` | control-plane | Lenovo IdeaPad 5 15ITL05(82FG) | Intel Core i7-1165G7(4C/8T) | 16GB DDR4 | NVMe 512GB(OS・Longhorn共用) | Ubuntu 24.04 LTS | `192.168.0.19` |
| `kurumi` | `rusk` | worker | HP ProLiant DL120 Gen9 | Intel Xeon E5-2650 v3(10C/20T) | 32GB DDR4 | SATA SSD 120GB(OS)、HDD 500GB×2(TopoLVM `hdd` VG) | Ubuntu 26.04 LTS | `192.168.0.101` |
| `biscuit` | `eclair` | control-plane | Dell OptiPlex 790 | Intel Core i5-2500(4C/4T) | 8GB DDR3 | SATA SSD 240GB(OS・SeaweedFS meta)、SATA HDD 1TB(SeaweedFS data) | Talos Linux | `192.168.120.15` |
| `berry` | `cheese` | control-plane | Raspberry Pi 4 Model B Rev 1.5 | ARM Cortex-A72(4C/4T) | 4GB | USB接続SATA SSD 240GB(OS・k3s) | NixOS(aarch64) | `192.168.110.14` |

## kurumiクラスタのノード詳細

### cake

- 役割はcontrol-planeで、taintはありません。
- マザーボードはASRock B660M Phantom Gaming 4です。
- CPUは12th Gen Intel Core i5-12400F(6コア/12スレッド、VT-x対応、1 NUMAノード)です。
- GPUはNVIDIA GeForce GTX 1070(8GB、Pascal、Compute Capability 6.1)を搭載し、Kubernetes上で`nvidia.com/gpu: 1`として割り当て可能です。
- メモリは合計48GB(最大64GB、4スロット全使用)で、G.Skill F4-2666C19-8GNT 8GB×2とG.Skill F4-3200C16-16GIS 16GB×2の混在のためDDR4-2133 MT/sで動作しています。
- スワップは`/swap.img`(8GiB)が有効です。
- OSはUbuntu 24.04 LTS(x86_64)です。
- 物理ストレージ構成は次のとおりです。
  - `nvme1n1`(Silicon Motion SM2263EN/SM2263XT、512GB NVMe SSD)をOSディスクとして使用しています。`/boot/efi`(vfat)、`/boot`(ext4)、LVM `ubuntu-vg/ubuntu-lv`(`/`にマウント)に分割しています。
  - `nvme0n1`(KIOXIA-EXCERIA G2 SSD、1TB NVMe SSD)の`nvme0n1p1`(ext4)を`/mnt/nvme/longhorn`にマウントし、Longhornの`nvme-disk-1`として使用しています。
  - `sda`(Crucial CT1000MX500SSD1、1TB SATA SSD)の`sda2`(ext4)を`/mnt/data`にマウントし、Longhornの`sata-disk-1`として使用しています。
- ネットワークは`enp0s31f6`(Intel Ethernet Connection(17) I219-V、`e1000e`、1GbE)です。固定IPv4は`192.168.0.25/24`で、`keepalived`のVIP`192.168.0.17/32`を保持します。
- Kubernetes上の容量はCPU 12コア、hugepages-2Mi 2Gi、nvidia.com/gpu 1、pods上限300です。
- 主なラベルは`storage.walnuts.dev/fast=true`、`topology.kubernetes.io/region=ap-japan-kansai`、`topology.kubernetes.io/zone=iwakura`、`topology.kubernetes.io/rack=rack1`です。

### hotate

- 役割はcontrol-planeで、taintはありません。
- 機種はTrigkey Green G4です。
- CPUはIntel Processor N100(4コア/4スレッド、VT-x対応、1 NUMAノード)です。
- GPUは内蔵のIntel Alder Lake-N UHD Graphicsです。
- メモリは合計32GB(最大64GB、2スロット中1スロット使用)で、DDR4-3200 MT/s SODIMMを1枚搭載しています。
- スワップは`/swap.img`(4GiB)が有効です。
- OSはUbuntu 24.04 LTS(x86_64)です。
- 物理ストレージは`nvme0n1`(KIOXIA-EXCERIA PLUS G3 SSD、1TB NVMe SSD)のみです。`/boot/efi`(vfat)、`/boot`(ext4)、LVM `ubuntu-vg/ubuntu-lv`(`/`にマウント)に分割し、OSとLonghorn(`/var/lib/longhorn/`)で共用しています。
- ネットワークは有線`enp1s0`(Realtek RTL8111/8168/8211/8411、`r8169`、1GbE)と無線`wlo1`(Intel CNVi Wi-Fi、未使用)です。固定IPv4は`192.168.0.26/24`です。
- 主なラベルは`storage.walnuts.dev/fast=true`、`topology.kubernetes.io/region=ap-japan-kansai`、`topology.kubernetes.io/zone=iwakura`、`topology.kubernetes.io/rack=rack1`です。

### lemon

- 役割はcontrol-planeで、taintはありません。
- 機種はLenovo IdeaPad 5 15ITL05(型番82FG)です。
- CPUは11th Gen Intel Core i7-1165G7(4コア/8スレッド、VT-x対応、1 NUMAノード)です。
- GPUは内蔵のIntel TigerLake-LP GT2 Iris Xe Graphicsです。
- メモリは合計16GB(最大16GB、オンボード2チャネル)で、SK Hynix HMAA1GS6CJR6N-XN(DDR4-3200 MT/s)8GB×2です。
- スワップは無効です。
- OSはUbuntu 24.04 LTS(x86_64)です。
- 物理ストレージは`nvme0n1`(Samsung MZALQ512HALU-000L2、512GB NVMe SSD)のみです。`/boot/efi`(vfat)、`/boot`(ext4)、LVM `vg-weohsv/lv-segljn`(`/`にマウント)に分割し、OSとLonghorn(`/var/lib/longhorn/`)で共用しています。
- ネットワークはUSB有線LANアダプタ(ASIX AX88179 Gigabit Ethernet、`cdc_ncm`)と無線`wlp0s20f3`(Intel Wi-Fi 6 AX201、未使用)です。固定IPv4は`192.168.0.19/24`です。
- 主なラベルは`storage.walnuts.dev/fast=true`です。

### rusk

- 役割はworkerで、taintはありません。
- 機種はHP ProLiant DL120 Gen9です。
- CPUはIntel Xeon E5-2650 v3(10コア/20スレッド、VT-x対応、1 NUMAノード)です。
- GPUはオンボードのMatrox MGA G200EHです。
- メモリは合計32GB(最大1TB、8スロット中4スロット使用)で、HP `752368-081` 8GB DDR4-2133 MT/sを`PROC 1 DIMM 1/3/6/8`に搭載しています。
- スワップは`/swap.img`(8GiB)が有効です。
- OSはUbuntu 26.04 LTS(x86_64)です。
- ストレージコントローラーはHP Smart Array P440(Slot 1、キャッシュ4.0GB)で、3本の物理ドライブがそれぞれFault Tolerance 0の独立したLogical Driveとして構成されています。
  - `sda`(Logical Drive 1、Caching Disabled)の実体はApacer AS340 120GB SATA SSDです。`/boot/efi`(vfat)、`/boot`(ext4)、LVM `ubuntu-vg/ubuntu-lv`(`/`にマウント)に分割しています。
  - `sdb`(Logical Drive 2、Caching Enabled)の実体はTOSHIBA MQ01ABF0 500GB SATA HDDです。
  - `sdc`(Logical Drive 3、Caching Enabled)の実体はWDC WD5000LPVX-1 500GB SATA HDDです。
  - `sdb`と`sdc`をLVM VG `hdd`にまとめ、TopoLVM(`topolvm-hdd` StorageClass)で使用しています。
- ネットワークはオンボードのBroadcom NetXtreme BCM5720×2(`ens3f0`/`ens3f1`、`tg3`)と、PCIeのIntel I350×2(`eno1`/`eno2`、`igb`)です。`ens3f0`(1GbE)に固定IPv4`192.168.0.101/24`が割り当てられています。
- Kubernetes上の容量はCPU 20コア、hugepages-2Mi 2Gi、pods上限300です。
- 主なラベルは`storage.walnuts.dev/slow=true`、`topolvm.io/enabled=true`、`topolvm.io/lvmd-config=rusk`、`topology.topolvm.io/node=rusk`です。

### kurumiのストレージ構成

- Longhornのノード設定は次のとおりです。
  - `cake`はスケジュール有効で、`/var/lib/longhorn/`(スケジュール無効)、`/mnt/nvme/longhorn`(`nvme-disk-1`)、`/mnt/data/longhorn`(`sata-disk-1`)の3ディスクを登録しています。
  - `hotate`と`lemon`はスケジュール有効で、`/var/lib/longhorn/`を使用しています。
  - `rusk`はノード単位でLonghornのスケジュールが無効です。
- 利用可能なStorageClassは`longhorn`(default)、`longhorn-local`、`longhorn-local-encrypted`、`longhorn-local-temporary`、`longhorn-single`、`longhorn-single-encrypted`、`longhorn-coder-workspace`、`longhorn-static`、`local-path`、`topolvm-hdd`です。

## biscuitクラスタのノード詳細

### eclair

- 役割はcontrol-planeで、taintは削除されており全ワークロードをスケジュール可能です。
- 機種はDell OptiPlex 790です。
- CPUはIntel Core i5-2500(4コア/4スレッド)です。
- GPUは内蔵のIntel 2nd Generation Core Processor Family Integrated Graphicsです。
- メモリは合計8GB(4スロット中2スロット使用)で、Samsung `M378B5273CH0-CH9` 4GB DDR3-1333 MT/sを2枚搭載しています。
- OSはTalos Linux(x86_64)で、設定は[`terraform/stacks/talos-biscuit`](../terraform/stacks/talos-biscuit/)で管理しています。
- 物理ストレージ構成は次のとおりです。
  - `sda`(ADATA SU650、240GB SATA SSD)はGPTで`EFI`(vfat)、`META`、`STATE`(xfs)、`ETCD`(xfs、`/var/lib/etcd`)、`CRI`(xfs、`/var/lib/containerd`)、`EPHEMERAL`(xfs、`/var`)、`u-seaweedfs-meta`(xfs、`/var/mnt/seaweedfs-meta`)の7パーティションに分割しています。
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
