# Init

## 前提

- OS: Ubuntu24.04

## 初期設定

- [zsh&dotfile](https://github.com/walnuts1018/dotfiles)

## ラズパイのみ

```bash
sudo sed -i 's/$/ cgroup_enable=cpuset cgroup_memory=1 cgroup_enable=memory/g' /boot/firmware/cmdline.txt
```

再起動

```bash
sudo su
rpi-eeprom-update -a
echo -n "dtoverlay=cma,cma-64
dtoverlay=disable-bt
dtoverlay=disable-wifi
dtparam=watchdog=on
" >> /boot/firmware/config.txt

exit
```

### Raspberry Pi OS カスタムビルド

\#\# TODO

## Timezone

```bash
sudo timedatectl set-timezone Asia/Tokyo
```

## IP 固定

インストールの時にやる

## crio

```bash
cat <<EOF | sudo tee /etc/modules-load.d/crio.conf
overlay
br_netfilter
EOF
sudo modprobe overlay
sudo modprobe br_netfilter
cat <<EOF | sudo tee /etc/sysctl.d/99-kubernetes-cri.conf
net.bridge.bridge-nf-call-iptables  = 1
net.ipv4.ip_forward = 1
net.ipv4.ip_nonlocal_bind = 1
net.bridge.bridge-nf-call-ip6tables = 1
EOF
sudo sysctl --system
```

```bash
sudo apt update
sudo apt install -y software-properties-common curl
```

```bash
curl -fsSL https://download.opensuse.org/repositories/isv:/cri-o:/stable:/v1.36/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/cri-o-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/cri-o-apt-keyring.gpg] https://download.opensuse.org/repositories/isv:/cri-o:/stable:/v1.36/deb/ /" | sudo tee /etc/apt/sources.list.d/cri-o.list
```

```bash
sudo apt update
sudo apt install -y cri-o
sudo systemctl daemon-reload
sudo systemctl enable crio
sudo systemctl start crio
````

## k8s 本体

```bash
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.36/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.36/deb/ /" | sudo tee /etc/apt/sources.list.d/kubernetes.list

sudo apt update
sudo apt install -y kubelet kubeadm kubectl

cat <<EOF | sudo tee /etc/default/kubelet
KUBELET_EXTRA_ARGS=--container-runtime-endpoint='unix:///var/run/crio/crio.sock'
EOF
```

```bash
sudo systemctl daemon-reload
sudo systemctl enable kubelet
sudo systemctl start kubelet
```

## nginx & keepalived

```bash
sudo apt install -y curl gnupg2 ca-certificates lsb-release ubuntu-keyring
curl https://nginx.org/keys/nginx_signing.key | sudo gpg --dearmor | sudo tee /usr/share/keyrings/nginx-archive-keyring.gpg >/dev/null
echo "deb [signed-by=/usr/share/keyrings/nginx-archive-keyring.gpg] http://nginx.org/packages/ubuntu `lsb_release -cs` nginx" | sudo tee /etc/apt/sources.list.d/nginx.list
echo -e "Package: *\nPin: origin nginx.org\nPin: release o=nginx\nPin-Priority: 900\n" | sudo tee /etc/apt/preferences.d/99nginx
sudo apt update
sudo apt install keepalived nginx -y
```

```bash
cat <<EOF | sudo tee /etc/nginx/nginx.conf
user  nginx;
worker_processes  auto;

error_log  /var/log/nginx/error.log notice;
pid        /var/run/nginx.pid;


events {
    worker_connections  1024;
}

stream {
  upstream kube_apiserver {
    least_conn;
    server $(hostname -I | cut -f1 -d' '):6443;
    }

  server {
    listen        16443;
    proxy_pass    kube_apiserver;
    proxy_timeout 10m;
    proxy_connect_timeout 1s;
  }
}

http {
    include       /etc/nginx/mime.types;
    default_type  application/octet-stream;

    log_format  main  '\$remote_addr - \$remote_user [\$time_local] "\$request" '
                      '\$status \$body_bytes_sent "\$http_referer" '
                      '"\$http_user_agent" "\$http_x_forwarded_for"';

    access_log  /var/log/nginx/access.log  main;

    sendfile        on;
    #tcp_nopush     on;

    keepalive_timeout  65;

    #gzip  on;

    include /etc/nginx/conf.d/*.conf;
}
EOF
```

```bash
cat <<EOF | sudo tee /etc/keepalived/chk_nginx_status.sh
#!/usr/bin/bash
systemctl is-active nginx
EOF

cat <<EOF | sudo tee /etc/keepalived/chk_nginx_proc.sh
#!/usr/bin/bash

timeout 5 curl -k https://localhost:16443
status=\$?

if [ \$status -eq 0 ]; then
  logger "nginx processes are alive."
  exit 0
elif [ \$status -eq 130 ]; then
  logger "nginx process is hanging up."
  exit 1
else
  logger "Something is wrong."
  exit 1
fi
EOF

cat <<EOF | sudo tee /etc/keepalived/maintenance.sh
#!/bin/sh

[ -f "/etc/keepalived/maintenance" ] && exit 1

exit 0
EOF
```

```bash
cat <<EOF | sudo tee /etc/keepalived/keepalived.conf
! Configuration File for keepalived

global_defs {
}

vrrp_script chk_nginx {
    script "/etc/keepalived/chk_nginx_status.sh"
    interval 2
    fall 2
    rise 2
}

vrrp_script chk_nginx_processes {
    script "/etc/keepalived/chk_nginx_proc.sh"
    interval 2
    fall 2
    rise 2
}

vrrp_script maintenance_mode {
    script "/etc/keepalived/maintenance.sh"
    interval 2
    weight 50
}

vrrp_instance VI_1 {
    state MASTER / BACKUP # to be changed
    interface eth0 # to be changed
    virtual_router_id 51
    priority 120 # to be changed
    advert_int 1
    virtual_ipaddress {
        192.168.0.17 # to be changed
    }
    track_script {
      chk_nginx
      chk_nginx_processes
      maintenance_mode
    }
}
EOF
```

```bash
sudo useradd keepalived_script
sudo chmod +x /etc/keepalived/*.sh

sudo systemctl enable keepalived
sudo systemctl start keepalived

sudo systemctl enable nginx
sudo systemctl start nginx
```

## longhorn

```bash
sudo apt -y install open-iscsi nfs-common
sudo systemctl start iscsid
sudo systemctl enable iscsid
```

```bash
cat <<EOF | sudo tee /etc/modules-load.d/longhorn.conf
nvme_tcp
vfio_pci
uio_pci_generic
dm_crypt
EOF
sudo modprobe nvme_tcp
sudo modprobe vfio_pci
sudo modprobe uio_pci_generic
sudo modprobe dm_crypt

cat <<EOF | sudo tee /etc/sysctl.d/99-longhorn.conf
vm.nr_hugepages = 1024
EOF
sudo sysctl --system

cat <<EOF | sudo tee /etc/multipath.conf
defaults {
    user_friendly_names yes
}

blacklist {
    devnode "^sd[a-z0-9]+"
}
EOF
sudo systemctl restart multipathd.service
```

## kubeadm

```bash
rm kubeadm-config.yaml
echo "apiVersion: kubeadm.k8s.io/v1beta4
kind: ClusterConfiguration
clusterName: kurumi
controlPlaneEndpoint: 192.168.0.17:16443
apiServer:
  extraArgs:
  - name: feature-gates
    value: "ImageVolume=true"
controllerManager:
  extraArgs:
  - name: feature-gates
    value: "ImageVolume=true"
scheduler:
  extraArgs:
  - name: feature-gates
    value: "ImageVolume=true"
---
apiVersion: kubeadm.k8s.io/v1beta4
kind: InitConfiguration
nodeRegistration:
  criSocket: unix:///var/run/crio/crio.sock
---
apiVersion: kubelet.config.k8s.io/v1beta1
kind: KubeletConfiguration
failSwapOn: false
featureGates:
  ImageVolume: true
memorySwap:
  swapBehavior: LimitedSwap" > kubeadm-config.yaml

sudo kubeadm init --config kubeadm-config.yaml
```

再試行してるうちに ↓

## swap support

```bash
sudo vim /var/lib/kubelet/kubeadm-flags.env
```

`--feature-gates=NodeSwap=true` を追加

## kubelet serving certificate

kubeletの提供証明書が自己署名のままだと、metrics-serverなどのkubeletへのTLS検証が失敗する。各ノードでクラスタCAに署名させる。

```bash
sudo cp -a /var/lib/kubelet/config.yaml /var/lib/kubelet/config.yaml.bak
grep -q '^serverTLSBootstrap:' /var/lib/kubelet/config.yaml || echo 'serverTLSBootstrap: true' | sudo tee -a /var/lib/kubelet/config.yaml
sudo systemctl restart kubelet
```

`kubernetes.io/kubelet-serving`のCSRは`kubelet-csr-approver`が承認する。

## kube-apiserver memory

APIサーバーのGo heapとschedulerの配置判断を調整するため、`/etc/kubernetes/manifests/kube-apiserver.yaml`に`GOGC`、`GOMEMLIMIT`、メモリrequestを設定している。`GOMEMLIMIT`はGo runtimeのsoft limitであり、Podのメモリlimitではない。

- cakeとhotate: `GOMEMLIMIT=5GiB`、`resources.requests.memory=6Gi`。直近24時間の最大working setはcakeが約4.84GiB、hotateが約5.05GiBだった。
- lemon: `GOMEMLIMIT=4GiB`、`resources.requests.memory=5Gi`。メモリlimitは設定しない。requestはGo runtime外のメモリ使用量を含むscheduler向けの予約値で、Nodeに固定されたDBやstorage Podの余裕を残しつつ、他のPodをlemonへ過剰配置しないために設定する。

`kubeadm upgrade`は静的Podのマニフェストを`kubeadm-config` ConfigMapから再生成する。このConfigMapには`GOGC`、`GOMEMLIMIT`、リソースrequestの設定が入っていないため、アップグレード後は各ノードの値を再設定し、lemonが`GOMEMLIMIT=4GiB`とメモリrequest`5Gi`になっていることを確認する。

## ノードのIPv6アドレス

`fd7e:bc2d:5f4a:100::/64`の安定アドレスを各ノードに付与している(lemon `::19`、cake `::25`、hotate `::26`、rusk `::101`)。CiliumのIPv6 BGPピアは`fd7e:bc2d:5f4a:100::1`で、ルーターのneighbor定義と送信元アドレスが一致する必要がある。SLAACのランダムなアドレスのままだとセッションが確立しない。

- lemon: NetworkManagerで`ipv6.method auto`(RA/SLAAC有効)にしつつ、`ipv6.addresses fd7e:bc2d:5f4a:100::19/64`を静的ULAとして併用。
- cake/hotate/rusk: netplanの既存設定にアドレスを追記し、`accept-ra: true`・`dhcp6: true`のまま。hotateのnetplanはcloud-initが生成するため、`/etc/cloud/cloud.cfg.d/99-disable-network-config.cfg`で再生成を止めている。

## デュアルスタック

- kube-apiserverの`--service-cluster-ip-range`に`fd7e:bc2d:5f4a:1200::/112`を追加し、`kubeadm-config` ConfigMapの`networking.serviceSubnet`も同じ値に更新している。Serviceは`PreferDualStack`でIPv6のClusterIPも取得できる。
- 各ノードの`/var/lib/kubelet/kubeadm-flags.env`に`--node-ip=<IPv4>,<ULA>`を設定している(lemon `::19`、cake `::25`、hotate `::26`、rusk `::101`)。IPv6側はSLAACのアドレスではなく安定したULAを使う。
- Ciliumは`ipv6.enabled=true`、`clusterPoolIPv6PodCIDRList: fd7e:bc2d:5f4a:1100::/56`で動作し、各ノードに`/64`を割り当てる。
- CiliumのIPv6 BGPセッションの送信元は静的ULAではなくSLAACのULAアドレスになる。vanilla側で`protocols bgp listen range fd7e:bc2d:5f4a:100::/64 peer-group KURUMI-V6`を設定し、動的neighborとして受け入れている。
- `/etc/kubernetes/manifests`に`kube-apiserver.yaml.bak-*`のようなバックアップを置くと、kubeletが拡張子を問わず全ファイルをPodとして読み、古いバックアップが有効になる。バックアップは別ディレクトリに置く。

RAは全ノードで有効にしておく。BGPの送信元には静的ULAを使い(`172.25.0/24`宛の送信元選択で静的ULAが選ばれることを`ip -6 route get fd7e:bc2d:5f4a:100::1`で確認)、GUAは`ipv6-prefix-operator`が`DynamicPrefix`の観測元として必要とする。

## kubeconfig

```bash
sudo rm -r .kube
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config
```

## kubeproxy

```bash
kubectl -n kube-system delete ds kube-proxy
kubectl -n kube-system delete cm kube-proxy
```

## taint

```bash
kubectl taint node $(hostname) node-role.kubernetes.io/control-plane:NoSchedule-
```

## join

### Control Plane

```bash
echo "sudo" $(sudo kubeadm token create --print-join-command) "--control-plane --certificate-key" $(sudo kubeadm init phase upload-certs --upload-certs | tail -n 1) "--cri-socket unix:///var/run/crio/crio.sock"
```

👆 を実行

### Worker

```bash
echo "sudo" $(sudo kubeadm token create --print-join-command) "--cri-socket unix:///var/run/crio/crio.sock"
```

👆 を実行

## helm

```bash
curl https://baltocdn.com/helm/signing.asc | gpg --dearmor | sudo tee /usr/share/keyrings/helm.gpg > /dev/null
sudo apt-get install apt-transport-https --yes
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/helm.gpg] https://baltocdn.com/helm/stable/debian/ all main" | sudo tee /etc/apt/sources.list.d/helm-stable-debian.list
sudo apt-get update
sudo apt-get install helm
```

## labels

```bash
kubectl label nodes peach walnuts.dev/ondemand=true
```

## 1Password

```shell
helm repo add 1password https://1password.github.io/connect-helm-charts/
helm install onepassword-connect -n onepassword --create-namespace  1password/connect --set-literal connect.credentials="$(op read "op://kurumi/kurumi Credentials File/1password-credentials.json")" --set operator.create=true --set operator.token.value="$(op item get mhc7wnb4oe3kevaiubx3cxz7du --reveal --fields label=credential)"
```

## MaxPods

```shell
kubectl -n kube-system edit cm kubelet-config
```

下を追記

```yaml
maxPods: 250
```
