# Vanilla

```sh
sudo install -d -m 700 /config/tailscale
add container image docker.io/tailscale/tailscale:v1.106.6@sha256:320b8f8a9adcec597b44350b2e7eac78a7d0736b58853c49b9ec1d0da2c4a68b
```

Tailscaleの初回認証後、管理コンソールで`192.168.4.1/32`のSubnet Routeを承認します。Tailnet内の端末間通信はTailscale policyで制限せず、サブネットへの通信はVyOSのfirewallで制御します。初回認証はVyOS上で`sudo podman exec -it tailscale tailscale up --hostname=vanilla --advertise-routes=192.168.4.1/32 --accept-routes=false --accept-dns=false`を実行します。

```sh
mise run network:render
```

```sh
scp network/.generated/vanilla/config.boot vyos@vyos.example.net:next.config
scp network/.generated/vanilla/v6plus-fcs.env vyos@vyos.example.net:v6plus-fcs.env
scp network/vanilla/config/scripts/v6plus-prefix-watch.sh vyos@vyos.example.net:v6plus-prefix-watch.sh
scp network/vanilla/config/scripts/vyos-postconfig-bootup.script vyos@vyos.example.net:vyos-postconfig-bootup.script
```

```sh
sudo install -d -m 700 /config/auth
sudo install -d -m 755 /config/scripts
sudo install -m 600 /home/vyos/v6plus-fcs.env /config/auth/v6plus-fcs.env
sudo install -m 700 /home/vyos/v6plus-prefix-watch.sh /config/scripts/v6plus-prefix-watch.sh
sudo install -o root -m 755 /home/vyos/vyos-postconfig-bootup.script /config/scripts/vyos-postconfig-bootup.script
sudo install -m 600 /home/vyos/next.config /config/next.config
rm -f /home/vyos/v6plus-fcs.env /home/vyos/v6plus-prefix-watch.sh /home/vyos/next.config /home/vyos/vyos-postconfig-bootup.script
```

```text
configure
load /config/next.config
compare
commit-confirm 10
```

```text
confirm
save
exit
```

```sh
sudo /config/scripts/vyos-postconfig-bootup.script
sudo /config/scripts/v6plus-prefix-watch.sh
```
