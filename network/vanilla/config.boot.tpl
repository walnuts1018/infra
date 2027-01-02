container {
    network netbird {
        no-name-server
        prefix "192.168.20.0/29"
    }
    name netbird {
        image "docker.io/netbirdio/netbird:0.86.0@sha256:7f81a50e7c72d5c5503316cf1515052519defda2a291794f52d3bc2b0bac32d7"
        capability "net-admin"
        capability "net-raw"
        device tun {
            source "/dev/net/tun"
            destination "/dev/net/tun"
        }
        environment NB_MANAGEMENT_URL {
            value "https://netbird.walnuts.dev:443"
        }
        environment NB_HOSTNAME {
            value "vanilla"
        }
        environment NB_LOG_FILE {
            value "console"
        }
        memory "256"
        name-server "192.168.12.135"
        name-server "1.1.1.1"
        network netbird {
            address "192.168.20.2"
            mac "02:b5:74:10:6a:73"
        }
        restart "always"
        sysctl {
            parameter net.ipv4.ip_forward {
                value "1"
            }
            parameter net.ipv4.conf.all.src_valid_mark {
                value "1"
            }
        }
        volume state {
            source "/config/netbird"
            destination "/var/lib/netbird"
            mode "rw"
        }
    }
    network tailscale {
        no-name-server
        prefix "172.31.254.0/29"
    }
    name tailscale {
        image "docker.io/tailscale/tailscale:v1.106.6@sha256:320b8f8a9adcec597b44350b2e7eac78a7d0736b58853c49b9ec1d0da2c4a68b"
        capability "net-admin"
        device tun {
            source "/dev/net/tun"
            destination "/dev/net/tun"
        }
        environment TS_ACCEPT_DNS {
            value "false"
        }
        environment TS_EXTRA_ARGS {
            value "--accept-routes=false"
        }
        environment TS_DEBUG_FIREWALL_MODE {
            value "nftables"
        }
        environment TS_HOSTNAME {
            value "vanilla"
        }
        environment TS_ROUTES {
            value "192.168.4.1/32"
        }
        environment TS_STATE_DIR {
            value "/var/lib/tailscale"
        }
        environment TS_USERSPACE {
            value "false"
        }
        memory "256"
        name-server "1.1.1.1"
        name-server "8.8.8.8"
        network tailscale {
            address "172.31.254.2"
        }
        restart "always"
        sysctl {
            parameter net.ipv4.ip_forward {
                value "1"
            }
            parameter net.ipv4.conf.all.src_valid_mark {
                value "1"
            }
        }
        volume state {
            source "/config/tailscale"
            destination "/var/lib/tailscale"
            mode "rw"
        }
    }
}
firewall {
    group {
        ipv6-address-group KURUMI-NODES-V6 {
            address "fd7e:bc2d:5f4a:100::19"
            address "fd7e:bc2d:5f4a:100::25"
            address "fd7e:bc2d:5f4a:100::26"
            address "fd7e:bc2d:5f4a:100::101"
            address "fd7e:bc2d:5f4a:199::2"
        }
        address-group KURUMI-NODES {
            address "192.168.0.19"
            address "192.168.0.25"
            address "192.168.0.26"
            address "192.168.0.101"
            address "192.168.199.2"
        }
        address-group CLUSTER-MANAGERS {
            address "192.168.100.4"
            address "192.168.100.6"
            address "192.168.100.7"
        }
        address-group TRUSTED_USERS {
            address "192.168.100.4"
            address "192.168.100.6"
            address "192.168.100.7"
            address "192.168.100.11"
        }
        port-group MAIL_PORTS {
            port "25"
            port "465"
            port "587"
            port "993"
        }
        port-group WEB_PORTS {
            port "80"
            port "443"
        }
    }
    ipv4 {
        forward {
            filter {
                default-action "drop"
                rule 1 {
                    action "drop"
                    state "invalid"
                }
                rule 5 {
                    action "drop"
                    destination {
                        address "192.168.4.0/24"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                }
                rule 6 {
                    action "drop"
                    destination {
                        address "192.168.4.0/24"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                }
                rule 10 {
                    action "accept"
                    state "established"
                    state "related"
                }
                rule 20 {
                    action "accept"
                    destination {
                        address "192.168.4.0/24"
                    }
                    inbound-interface {
                        name "pod-netbird"
                    }
                    outbound-interface {
                        name "eth0.10"
                    }
                    source {
                        address "192.168.20.2/32"
                    }
                }
                rule 21 {
                    action "accept"
                    destination {
                        address "192.168.0.0/24"
                    }
                    inbound-interface {
                        name "pod-netbird"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    source {
                        address "192.168.20.2/32"
                    }
                }
                rule 22 {
                    action "accept"
                    inbound-interface {
                        name "pod-netbird"
                    }
                    outbound-interface {
                        name "tun0"
                    }
                    source {
                        address "192.168.20.2/32"
                    }
                }
                rule 23 {
                    action "accept"
                    description "tailscale container to WAN"
                    inbound-interface {
                        name "pod-tailscale"
                    }
                    outbound-interface {
                        name "tun0"
                    }
                    source {
                        address "172.31.254.2/32"
                    }
                }
                rule 30 {
                    action "accept"
                    protocol "icmp"
                }
                rule 100 {
                    action "accept"
                    destination {
                        address "192.168.0.0/24"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    source {
                        group {
                            address-group "TRUSTED_USERS"
                        }
                    }
                }
                rule 125 {
                    action "accept"
                    destination {
                        address "192.168.12.138"
                        group {
                            port-group "WEB_PORTS"
                        }
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.100.0/24"
                    }
                }
                rule 126 {
                    action "accept"
                    description "user VLAN hairpin mail to ingress"
                    destination {
                        address "192.168.12.138"
                        group {
                            port-group "MAIL_PORTS"
                        }
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.100.0/24"
                    }
                }
                rule 130 {
                    action "drop"
                    destination {
                        address "192.168.0.0/24"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    source {
                        address "192.168.100.0/24"
                    }
                }
                rule 140 {
                    action "accept"
                    description "server VLAN hairpin WEB to ingress"
                    destination {
                        address "192.168.12.138"
                        group {
                            port-group "WEB_PORTS"
                        }
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.0.0/24"
                    }
                }
                rule 145 {
                    action "accept"
                    description "server VLAN hairpin mail to ingress"
                    destination {
                        address "192.168.12.138"
                        group {
                            port-group "MAIL_PORTS"
                        }
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.0.0/24"
                    }
                }
                rule 160 {
                    action "accept"
                    description "server VLAN to esp32_thermohygrometer"
                    destination {
                        address "192.168.100.11"
                        group {
                            port-group "WEB_PORTS"
                        }
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "eth0.200"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.0.0/24"
                    }
                }
                rule 200 {
                    action "accept"
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "tun0"
                    }
                }
                rule 210 {
                    action "accept"
                    inbound-interface {
                        name "eth0.200"
                    }
                    outbound-interface {
                        name "eth0.250"
                    }
                }
                rule 211 {
                    action "accept"
                    description "user VLAN fallback to fixed IPv4"
                    inbound-interface {
                        name "eth0.200"
                    }
                    outbound-interface {
                        name "tun0"
                    }
                }
                rule 250 {
                    action "accept"
                    description "allow any to 192.168.12.0/24"
                    destination {
                        address "192.168.12.0/24"
                    }
                    source {
                        address "192.168.0.0/16"
                    }
                }
                rule 251 {
                    action "accept"
                    description "biscuit backup S3"
                    destination {
                        address "192.168.16.10"
                        port "443,9443"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        group {
                            address-group "KURUMI-NODES"
                        }
                    }
                }
                rule 252 {
                    action "accept"
                    description "biscuit backup S3"
                    destination {
                        address "192.168.16.10"
                        port "443"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    protocol "tcp"
                    source {
                        group {
                            address-group "CLUSTER-MANAGERS"
                        }
                    }
                }
                rule 253 {
                    action "accept"
                    description "biscuit backup S3"
                    destination {
                        address "192.168.16.10"
                        port "443"
                    }
                    inbound-interface {
                        name "pod-netbird"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.20.2"
                    }
                }
                rule 254 {
                    action "drop"
                    destination {
                        address "192.168.16.10"
                    }
                }
                rule 255 {
                    action "accept"
                    destination {
                        address "192.168.16.0/24"
                    }
                    source {
                        address "192.168.0.0/16"
                    }
                }
                rule 256 {
                    action "accept"
                    description "managers to kurumi API VIP"
                    destination {
                        address "192.168.13.1/32"
                        port "6443"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        group {
                            address-group "CLUSTER-MANAGERS"
                        }
                    }
                }
                rule 257 {
                    action "accept"
                    description "netbird to kurumi API VIP"
                    destination {
                        address "192.168.13.1/32"
                        port "6443"
                    }
                    inbound-interface {
                        name "pod-netbird"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.20.2"
                    }
                }
                rule 258 {
                    action "accept"
                    description "berry to kurumi kube-apiserver cert-sync"
                    destination {
                        address "192.168.0.26/32"
                        port "6443"
                    }
                    inbound-interface {
                        name "eth0.110"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.110.14/32"
                    }
                }
                rule 259 {
                    action "accept"
                    description "kurumi nodes to kurumi API VIP"
                    destination {
                        address "192.168.13.1/32"
                        port "6443"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        group {
                            address-group "KURUMI-NODES"
                        }
                    }
                }
                rule 260 {
                    action "accept"
                    description "kurumi to berry argocd-agent/ui/metrics/webhook"
                    destination {
                        address "192.168.110.14"
                        port "30443,30444,30445,30446"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "eth0.110"
                    }
                    protocol "tcp"
                    source {
                        group {
                            address-group "KURUMI-NODES"
                        }
                    }
                }
                rule 261 {
                    action "accept"
                    description "berry to biscuit kube-apiserver cert-sync"
                    destination {
                        address "192.168.120.15/32"
                        port "6443"
                    }
                    inbound-interface {
                        name "eth0.110"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.110.14/32"
                    }
                }
                rule 270 {
                    action "accept"
                    description "chiffon wg0 to kurumi API VIP"
                    destination {
                        address "192.168.13.1/32"
                        port "6443"
                    }
                    inbound-interface {
                        name "wg0"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.199.2/32"
                    }
                }
                rule 271 {
                    action "accept"
                    description "chiffon wg0 to server VLAN"
                    inbound-interface {
                        name "wg0"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                }
                rule 272 {
                    action "accept"
                    description "server VLAN to chiffon wg0"
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "wg0"
                    }
                }
                rule 300 {
                    action "accept"
                    description "fixed IPv4 WEB to ingress"
                    destination {
                        address "192.168.12.138"
                        group {
                            port-group "WEB_PORTS"
                        }
                    }
                    inbound-interface {
                        name "tun0"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                }
                rule 301 {
                    action "accept"
                    description "fixed IPv4 NetBird STUN to Kubernetes"
                    destination {
                        address "192.168.12.142"
                        port "3478"
                    }
                    inbound-interface {
                        name "tun0"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "udp"
                }
                rule 302 {
                    action "accept"
                    description "fixed IPv4 mail to ingress"
                    destination {
                        address "192.168.12.138"
                        group {
                            port-group "MAIL_PORTS"
                        }
                    }
                    inbound-interface {
                        name "tun0"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                }
                rule 303 {
                    action "accept"
                    description "fixed IPv4 HTTP/3 to ingress"
                    destination {
                        address "192.168.12.138"
                        port "443"
                    }
                    inbound-interface {
                        name "tun0"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "udp"
                }
                rule 304 {
                    action "accept"
                    description "fixed IPv4 Webtop WebRTC to Kubernetes"
                    destination {
                        address "192.168.12.143"
                        port "59000"
                    }
                    inbound-interface {
                        name "tun0"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "udp"
                }
            }
        }
        input {
            filter {
                default-action "drop"
                rule 1 {
                    action "drop"
                    state "invalid"
                }
                rule 5 {
                    action "accept"
                    destination {
                        address "192.168.4.1"
                    }
                    inbound-interface {
                        name "pod-netbird"
                    }
                    source {
                        address "192.168.20.2/32"
                    }
                }
                rule 6 {
                    action "drop"
                    destination {
                        address "192.168.4.1"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                }
                rule 7 {
                    action "drop"
                    destination {
                        address "192.168.4.1"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                }
                rule 8 {
                    action "accept"
                    description "tailscale container to VyOS SSH"
                    destination {
                        address "192.168.4.1"
                        port "22"
                    }
                    inbound-interface {
                        name "pod-tailscale"
                    }
                    protocol "tcp"
                    source {
                        address "172.31.254.2/32"
                    }
                }
                rule 10 {
                    action "accept"
                    state "established"
                    state "related"
                }
                rule 20 {
                    action "accept"
                    inbound-interface {
                        name "lo"
                    }
                }
                rule 30 {
                    action "accept"
                    protocol "icmp"
                }
                rule 70 {
                    action "accept"
                    destination {
                        address "192.168.4.1"
                        port "22"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.4.0/24"
                    }
                }
                rule 100 {
                    action "accept"
                    destination {
                        port "53"
                    }
                    protocol "tcp_udp"
                    source {
                        address "192.168.0.0/24"
                    }
                }
                rule 110 {
                    action "accept"
                    destination {
                        port "53"
                    }
                    protocol "tcp_udp"
                    source {
                        address "192.168.100.0/24"
                    }
                }
                rule 120 {
                    action "accept"
                    destination {
                        port "67"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    protocol "udp"
                }
                rule 130 {
                    action "accept"
                    destination {
                        port "67"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    protocol "udp"
                }
                rule 140 {
                    action "accept"
                    destination {
                        port "161"
                    }
                    protocol "udp"
                    source {
                        address "192.168.0.0/24"
                    }
                }
                rule 145 {
                    action "accept"
                    destination {
                        port "9273"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.0.0/24"
                    }
                }
                rule 147 {
                    action "accept"
                    destination {
                        address "192.168.0.1"
                        port "161"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    protocol "udp"
                    source {
                        group {
                            address-group "KURUMI-NODES"
                        }
                    }
                }
                rule 150 {
                    action "accept"
                    destination {
                        port "179"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.0.0/24"
                    }
                }
                rule 152 {
                    action "accept"
                    description "kurumi kube-vip BGP"
                    destination {
                        port "179"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.13.0/24"
                    }
                }
                rule 155 {
                    action "accept"
                    destination {
                        port "179"
                    }
                    protocol "tcp"
                    source {
                        address "192.168.252.0/30"
                    }
                }
                rule 160 {
                    action "accept"
                    destination {
                        port "123"
                    }
                    protocol "udp"
                    source {
                        address "192.168.0.0/16"
                    }
                }
                rule 170 {
                    action "accept"
                    description "chiffon temporary WireGuard"
                    destination {
                        port "51820"
                    }
                    inbound-interface {
                        name "tun0"
                    }
                    protocol "udp"
                    source {
                        address "35.213.10.110/32"
                    }
                }
                rule 171 {
                    action "accept"
                    description "chiffon wg0 DNS"
                    destination {
                        port "53"
                    }
                    inbound-interface {
                        name "wg0"
                    }
                    protocol "tcp_udp"
                }
            }
        }
    }
    ipv6 {
        forward {
            filter {
                default-action "drop"
                rule 10 {
                    action "drop"
                    state "invalid"
                }
                rule 20 {
                    action "accept"
                    state "established"
                    state "related"
                }
                rule 30 {
                    action "accept"
                    protocol "icmpv6"
                }
                rule 40 {
                    action "drop"
                    inbound-interface {
                        name "eth0.20"
                    }
                    source {
                        address "!2000::/3"
                    }
                }
                rule 42 {
                    action "drop"
                    description "drop external traffic destined for ULA"
                    destination {
                        address "fc00::/7"
                    }
                    inbound-interface {
                        name "eth0.20"
                    }
                }
                rule 45 {
                    action "drop"
                    outbound-interface {
                        name "eth0.20"
                    }
                    source {
                        address "fc00::/7"
                    }
                }
                rule 50 {
                    action "accept"
                    destination {
                        address "fd7e:bc2d:5f4a:2300::10"
                        port "443,9443"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        group {
                            address-group "KURUMI-NODES-V6"
                        }
                    }
                }
                rule 55 {
                    action "drop"
                    destination {
                        address "fd7e:bc2d:5f4a:2300::/64"
                    }
                }
                rule 60 {
                    action "accept"
                    description "user VLAN to internal gateway HTTP/HTTPS"
                    destination {
                        address "fd7e:bc2d:5f4a:1300::137"
                        port "80,443"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        address "fd7e:bc2d:5f4a:200::/64"
                    }
                }
                rule 62 {
                    action "accept"
                    description "user VLAN to internal gateway HTTP/3"
                    destination {
                        address "fd7e:bc2d:5f4a:1300::137"
                        port "443"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "udp"
                    source {
                        address "fd7e:bc2d:5f4a:200::/64"
                    }
                }
                rule 63 {
                    action "accept"
                    description "user VLAN to public gateway HTTP/HTTPS"
                    destination {
                        address "fd7e:bc2d:5f4a:1300::138"
                        port "80,443"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        address "fd7e:bc2d:5f4a:200::/64"
                    }
                }
                rule 64 {
                    action "accept"
                    description "user VLAN to public gateway HTTP/3"
                    destination {
                        address "fd7e:bc2d:5f4a:1300::138"
                        port "443"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "udp"
                    source {
                        address "fd7e:bc2d:5f4a:200::/64"
                    }
                }
                rule 61 {
                    action "accept"
                    destination {
                        address "fd7e:bc2d:5f4a:1300::/112"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    source {
                        address "fd7e:bc2d:5f4a:100::/64"
                    }
                }
                rule 70 {
                    action "accept"
                    destination {
                        address "2000:0:0:f0::1"
                        address-mask "e000:0:0:ff:ffff:ffff:ffff:ffff"
                        port "80,443"
                    }
                    inbound-interface {
                        name "eth0.20"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                }
                rule 71 {
                    action "accept"
                    destination {
                        address "2000:0:0:f0::1"
                        address-mask "e000:0:0:ff:ffff:ffff:ffff:ffff"
                        port "443"
                    }
                    inbound-interface {
                        name "eth0.20"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "udp"
                }
                rule 72 {
                    action "accept"
                    destination {
                        address "2000:0:0:f0::1"
                        address-mask "e000:0:0:ff:ffff:ffff:ffff:ffff"
                        port "80,443"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                }
                rule 73 {
                    action "accept"
                    destination {
                        address "2000:0:0:f0::1"
                        address-mask "e000:0:0:ff:ffff:ffff:ffff:ffff"
                        port "443"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "udp"
                }
                rule 74 {
                    action "accept"
                    destination {
                        address "2000:0:0:f0::1"
                        address-mask "e000:0:0:ff:ffff:ffff:ffff:ffff"
                        port "80,443"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                }
                rule 75 {
                    action "accept"
                    destination {
                        address "2000:0:0:f0::1"
                        address-mask "e000:0:0:ff:ffff:ffff:ffff:ffff"
                        port "443"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                    protocol "udp"
                }
                rule 100 {
                    action "accept"
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "eth0.20"
                    }
                }
                rule 105 {
                    action "accept"
                    description "chiffon wg0 to server VLAN IPv6"
                    inbound-interface {
                        name "wg0"
                    }
                    outbound-interface {
                        name "eth0.100"
                    }
                }
                rule 106 {
                    action "accept"
                    description "server VLAN to chiffon wg0 IPv6"
                    inbound-interface {
                        name "eth0.100"
                    }
                    outbound-interface {
                        name "wg0"
                    }
                }
                rule 110 {
                    action "accept"
                    inbound-interface {
                        name "eth0.200"
                    }
                    outbound-interface {
                        name "eth0.20"
                    }
                }
                rule 115 {
                    action "accept"
                    description "MAP-E outer IPv4-in-IPv6 to IX2215"
                    inbound-interface {
                        name "eth0.20"
                    }
                    outbound-interface {
                        name "eth0.251"
                    }
                    protocol "4"
                }
                rule 120 {
                    action "accept"
                    inbound-interface {
                        name "eth0.251"
                    }
                    outbound-interface {
                        name "eth0.20"
                    }
                }
            }
        }
        input {
            filter {
                default-action "drop"
                rule 10 {
                    action "drop"
                    state "invalid"
                }
                rule 20 {
                    action "accept"
                    state "established"
                    state "related"
                }
                rule 30 {
                    action "accept"
                    protocol "icmpv6"
                }
                rule 40 {
                    action "accept"
                    inbound-interface {
                        name "lo"
                    }
                }
                rule 50 {
                    action "accept"
                    destination {
                        port "546"
                    }
                    inbound-interface {
                        name "eth0.20"
                    }
                    protocol "udp"
                    source {
                        port "547"
                    }
                }
                rule 55 {
                    action "drop"
                    inbound-interface {
                        name "eth0.20"
                    }
                    source {
                        address "!2000::/3"
                    }
                }
                rule 60 {
                    action "accept"
                    destination {
                        address "fd7e:bc2d:5f4a:100::1"
                        port "179"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        group {
                            address-group "KURUMI-NODES-V6"
                        }
                    }
                }
                rule 61 {
                    action "accept"
                    destination {
                        address "fd7e:bc2d:5f4a:100::1"
                        port "179"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp"
                    source {
                        address "fd7e:bc2d:5f4a:100::15"
                    }
                }
                rule 100 {
                    action "accept"
                    destination {
                        port "53"
                    }
                    inbound-interface {
                        name "eth0.100"
                    }
                    protocol "tcp_udp"
                }
                rule 110 {
                    action "accept"
                    destination {
                        port "53"
                    }
                    inbound-interface {
                        name "eth0.200"
                    }
                    protocol "tcp_udp"
                }
                rule 120 {
                    action "accept"
                    description "chiffon wg0 DNS IPv6"
                    destination {
                        port "53"
                    }
                    inbound-interface {
                        name "wg0"
                    }
                    protocol "tcp_udp"
                }
            }
        }
    }
}
interfaces {
    ethernet eth0 {
        description "wan-and-lan"
        disable-flow-control
        hw-id "{{ op://Network/vanilla/interface_eth0_mac }}"
        vif 10 {
            address "192.168.4.1/24"
            description "management"
        }
        vif 20 {
            address "dhcpv6"
            description "wan"
            dhcpv6-options {
                duid "{{ op://Network/vanilla/dhcpv6_duid }}"
                pd 0 {
                    interface eth0.100 {
                        address "1"
                        sla-id "1"
                    }
                    interface eth0.200 {
                        address "1"
                        sla-id "2"
                    }
                    interface eth0.251 {
                        address "31354384210198528"
                        sla-id "0"
                    }
                    length "56"
                }
            }
            ipv6 {
                address {
                    autoconf
                }
            }
        }
        vif 100 {
            address "192.168.0.1/24"
            address "fd7e:bc2d:5f4a:100::1/64"
            description "server"
            ip {
                adjust-mss "clamp-mss-to-pmtu"
            }
        }
        vif 200 {
            address "192.168.100.1/24"
            address "fd7e:bc2d:5f4a:200::1/64"
            description "user"
            ip {
                adjust-mss "clamp-mss-to-pmtu"
            }
        }
        vif 250 {
            address "192.168.252.1/30"
            description "ix2215-map-e-ipv4-transit"
            ip {
                adjust-mss "clamp-mss-to-pmtu"
            }
        }
        vif 251 {
            description "ix2215-map-e-ipv6-transit"
        }
    }
    ethernet eth1 {
        description "onboard"
        hw-id "{{ op://Network/vanilla/interface_eth1_mac }}"
        offload {
            gro
        }
    }
    loopback lo {
    }
    tunnel tun0 {
        address "{{ op://Network/vanilla/wan_ipv4 }}/32"
        description "v6plus static 4-over-6"
        encapsulation "ipip6"
        ip {
            adjust-mss "clamp-mss-to-pmtu"
        }
        mtu "1460"
        remote "{{ op://Network/vanilla/tunnel_remote_ipv6 }}"
    }
    wireguard wg0 {
        address "192.168.199.1/30"
        address "fd7e:bc2d:5f4a:199::1/64"
        description "chiffon temporary GCE worker"
        mtu "1380"
        peer chiffon {
            allowed-ips "192.168.199.2/32"
            allowed-ips "fd7e:bc2d:5f4a:199::2/128"
            allowed-ips "10.244.4.0/24"
            allowed-ips "fd7e:bc2d:5f4a:1104::/64"
            persistent-keepalive "25"
            public-key "4j9eY+O2CLVmftEtlsNmjrVewUlity2zcy6pYSibgwM="
        }
        port "51820"
        private-key "{{ op://Network/vanilla/wg_chiffon_private_key }}"
    }
    wireless wlan0 {
        hw-id "{{ op://Network/vanilla/interface_wlan0_mac }}"
        physical-device "phy0"
    }
}
nat {
    destination {
        rule 100 {
            description "HTTP to ingress"
            destination {
                port "80"
            }
            inbound-interface {
                name "tun0"
            }
            protocol "tcp"
            translation {
                address "192.168.12.138"
            }
        }
        rule 110 {
            description "HTTPS to ingress"
            destination {
                port "443"
            }
            inbound-interface {
                name "tun0"
            }
            protocol "tcp"
            translation {
                address "192.168.12.138"
            }
        }
        rule 115 {
            description "HTTP/3 to ingress"
            destination {
                port "443"
            }
            inbound-interface {
                name "tun0"
            }
            protocol "udp"
            translation {
                address "192.168.12.138"
            }
        }
        rule 120 {
            description "NetBird STUN"
            destination {
                port "3478"
            }
            inbound-interface {
                name "tun0"
            }
            protocol "udp"
            translation {
                address "192.168.12.142"
            }
        }
        rule 125 {
            description "Webtop WebRTC"
            destination {
                port "59000"
            }
            inbound-interface {
                name "tun0"
            }
            protocol "udp"
            translation {
                address "192.168.12.143"
            }
        }
        rule 130 {
            description "SMTP to ingress"
            destination {
                port "25"
            }
            inbound-interface {
                name "tun0"
            }
            protocol "tcp"
            translation {
                address "192.168.12.138"
            }
        }
        rule 140 {
            description "SMTPS to ingress"
            destination {
                port "465"
            }
            inbound-interface {
                name "tun0"
            }
            protocol "tcp"
            translation {
                address "192.168.12.138"
            }
        }
        rule 150 {
            description "Submission to ingress"
            destination {
                port "587"
            }
            inbound-interface {
                name "tun0"
            }
            protocol "tcp"
            translation {
                address "192.168.12.138"
            }
        }
        rule 160 {
            description "IMAPS to ingress"
            destination {
                port "993"
            }
            inbound-interface {
                name "tun0"
            }
            protocol "tcp"
            translation {
                address "192.168.12.138"
            }
        }
        rule 190 {
            description "NetBird container HTTPS to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "443"
            }
            inbound-interface {
                name "pod-netbird"
            }
            protocol "tcp"
            source {
                address "192.168.20.2/32"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 195 {
            description "NetBird container STUN to service"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "3478"
            }
            inbound-interface {
                name "pod-netbird"
            }
            protocol "udp"
            source {
                address "192.168.20.2/32"
            }
            translation {
                address "192.168.12.142"
            }
        }
        rule 200 {
            description "server VLAN hairpin HTTP to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "80"
            }
            inbound-interface {
                name "eth0.100"
            }
            protocol "tcp"
            source {
                address "192.168.0.0/16"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 210 {
            description "server VLAN hairpin HTTPS to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "443"
            }
            inbound-interface {
                name "eth0.100"
            }
            protocol "tcp"
            source {
                address "192.168.0.0/16"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 220 {
            description "user VLAN hairpin HTTP to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "80"
            }
            inbound-interface {
                name "eth0.200"
            }
            protocol "tcp"
            source {
                address "192.168.100.0/24"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 230 {
            description "user VLAN hairpin HTTPS to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "443"
            }
            inbound-interface {
                name "eth0.200"
            }
            protocol "tcp"
            source {
                address "192.168.100.0/24"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 240 {
            description "server VLAN hairpin SMTP to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "25"
            }
            inbound-interface {
                name "eth0.100"
            }
            protocol "tcp"
            source {
                address "192.168.0.0/16"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 250 {
            description "server VLAN hairpin SMTPS to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "465"
            }
            inbound-interface {
                name "eth0.100"
            }
            protocol "tcp"
            source {
                address "192.168.0.0/16"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 260 {
            description "server VLAN hairpin Submission to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "587"
            }
            inbound-interface {
                name "eth0.100"
            }
            protocol "tcp"
            source {
                address "192.168.0.0/16"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 270 {
            description "server VLAN hairpin IMAPS to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "993"
            }
            inbound-interface {
                name "eth0.100"
            }
            protocol "tcp"
            source {
                address "192.168.0.0/16"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 280 {
            description "user VLAN hairpin SMTP to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "25"
            }
            inbound-interface {
                name "eth0.200"
            }
            protocol "tcp"
            source {
                address "192.168.100.0/24"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 290 {
            description "user VLAN hairpin SMTPS to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "465"
            }
            inbound-interface {
                name "eth0.200"
            }
            protocol "tcp"
            source {
                address "192.168.100.0/24"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 300 {
            description "user VLAN hairpin Submission to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "587"
            }
            inbound-interface {
                name "eth0.200"
            }
            protocol "tcp"
            source {
                address "192.168.100.0/24"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 310 {
            description "user VLAN hairpin IMAPS to ingress"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "993"
            }
            inbound-interface {
                name "eth0.200"
            }
            protocol "tcp"
            source {
                address "192.168.100.0/24"
            }
            translation {
                address "192.168.12.138"
            }
        }
        rule 320 {
            description "server VLAN hairpin Webtop WebRTC"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "59000"
            }
            inbound-interface {
                name "eth0.100"
            }
            protocol "udp"
            source {
                address "192.168.0.0/16"
            }
            translation {
                address "192.168.12.143"
            }
        }
        rule 330 {
            description "user VLAN hairpin Webtop WebRTC"
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}"
                port "59000"
            }
            inbound-interface {
                name "eth0.200"
            }
            protocol "udp"
            source {
                address "192.168.100.0/24"
            }
            translation {
                address "192.168.12.143"
            }
        }
    }
    source {
        rule 100 {
            description "server VLAN to v6plus"
            outbound-interface {
                name "tun0"
            }
            source {
                address "192.168.0.0/24"
            }
            translation {
                address "masquerade"
            }
        }
        rule 110 {
            description "user VLAN fallback to fixed IPv4"
            outbound-interface {
                name "tun0"
            }
            source {
                address "192.168.100.0/24"
            }
            translation {
                address "masquerade"
            }
        }
        rule 200 {
            description "hairpin to server VLAN"
            destination {
                address "192.168.12.138"
            }
            outbound-interface {
                name "eth0.100"
            }
            protocol "tcp"
            source {
                address "192.168.0.0/16"
            }
            translation {
                address "masquerade"
            }
        }
        rule 210 {
            description "hairpin Webtop WebRTC to server VLAN"
            destination {
                address "192.168.12.143"
            }
            outbound-interface {
                name "eth0.100"
            }
            protocol "udp"
            source {
                address "192.168.0.0/16"
            }
            translation {
                address "masquerade"
            }
        }
    }
}
policy {
    prefix-list6 BISCUIT-V6 {
        rule 10 {
            action "permit"
            prefix "fd7e:bc2d:5f4a:2300::10/128"
        }
    }
    prefix-list6 K8S-VIP-V6-IN {
        rule 10 {
            action "deny"
            le "128"
            prefix "2001:db8::/32"
        }
        rule 100 {
            action "permit"
            ge "128"
            le "128"
            prefix "2000::/3"
        }
    }
    prefix-list CILIUM-LOADBALANCER {
        rule 10 {
            action "permit"
            ge "32"
            le "32"
            prefix "192.168.12.0/24"
        }
        rule 15 {
            action "deny"
            prefix "192.168.16.10/32"
        }
        rule 20 {
            action "permit"
            ge "32"
            le "32"
            prefix "192.168.16.0/24"
        }
    }
    prefix-list BISCUIT-S3 {
        rule 10 {
            action "permit"
            prefix "192.168.16.10/32"
        }
    }
    prefix-list KURUMI-API {
        rule 10 {
            action "permit"
            ge "32"
            le "32"
            prefix "192.168.13.1/32"
        }
    }
    prefix-list IX-MAPE-DEFAULT {
        rule 10 {
            action "permit"
            prefix "0.0.0.0/0"
        }
    }
    prefix-list IX-MAPE-OUT {
        rule 10 {
            action "permit"
            prefix "192.168.100.0/24"
        }
    }
    route V4-EGRESS {
        interface "eth0.100"
        interface "eth0.200"
        rule 10 {
            destination {
                address "10.0.0.0/8"
            }
            set {
                table "main"
            }
        }
        rule 20 {
            destination {
                address "172.16.0.0/12"
            }
            set {
                table "main"
            }
        }
        rule 30 {
            destination {
                address "192.168.0.0/16"
            }
            set {
                table "main"
            }
        }
        rule 40 {
            destination {
                address "100.64.0.0/10"
            }
            set {
                table "main"
            }
        }
        rule 50 {
            destination {
                address "{{ op://Network/vanilla/wan_ipv4 }}/32"
            }
            set {
                table "main"
            }
        }
        rule 100 {
            set {
                table "100"
            }
            source {
                address "192.168.0.0/24"
            }
        }
        rule 110 {
            set {
                table "200"
            }
            source {
                address "192.168.100.0/24"
            }
        }
    }
    route-map BISCUIT-V6-IN {
        rule 10 {
            action "permit"
            match {
                ipv6 {
                    address {
                        prefix-list "BISCUIT-V6"
                    }
                }
            }
        }
        rule 100 {
            action "deny"
        }
    }
    route-map BISCUIT-IN {
        rule 10 {
            action "permit"
            match {
                ip {
                    address {
                        prefix-list "BISCUIT-S3"
                    }
                }
            }
        }
        rule 100 {
            action "deny"
        }
    }
    route-map CILIUM-IN {
        rule 10 {
            action "permit"
            match {
                ip {
                    address {
                        prefix-list "CILIUM-LOADBALANCER"
                    }
                }
            }
        }
        rule 100 {
            action "deny"
        }
    }
    route-map KURUMI-API-IN {
        rule 10 {
            action "permit"
            match {
                ip {
                    address {
                        prefix-list "KURUMI-API"
                    }
                }
            }
        }
        rule 100 {
            action "deny"
        }
    }
    route-map CILIUM-OUT {
        rule 100 {
            action "deny"
        }
    }
    route-map IX-MAPE-IN {
        rule 10 {
            action "permit"
            match {
                ip {
                    address {
                        prefix-list "IX-MAPE-DEFAULT"
                    }
                }
            }
            set {
                distance "20"
                table "200"
            }
        }
        rule 100 {
            action "deny"
        }
    }
    route-map IX-MAPE-OUT {
        rule 10 {
            action "permit"
            match {
                ip {
                    address {
                        prefix-list "IX-MAPE-OUT"
                    }
                }
            }
        }
        rule 100 {
            action "deny"
        }
    }
}
protocols {
    bgp {
        address-family {
            ipv6-unicast {
                maximum-paths {
                    ebgp "4"
                }
            }
            ipv4-unicast {
                maximum-paths {
                    ebgp "4"
                }
                network 192.168.100.0/24 {
                }
            }
        }
        listen {
            range fd7e:bc2d:5f4a:100::/64 {
                peer-group "KURUMI-V6"
            }
        }
        neighbor 192.168.0.19 {
            peer-group "CILIUM"
        }
        neighbor 192.168.0.25 {
            peer-group "CILIUM"
        }
        neighbor 192.168.0.26 {
            peer-group "CILIUM"
        }
        neighbor 192.168.0.101 {
            peer-group "CILIUM"
        }
        neighbor 192.168.13.19 {
            peer-group "KURUMI-API"
        }
        neighbor 192.168.13.25 {
            peer-group "KURUMI-API"
        }
        neighbor 192.168.13.26 {
            peer-group "KURUMI-API"
        }
        neighbor fd7e:bc2d:5f4a:120::15 {
            peer-group "BISCUIT-V6"
        }
        neighbor fd7e:bc2d:5f4a:100::19 {
            peer-group "KURUMI-V6"
        }
        neighbor fd7e:bc2d:5f4a:100::25 {
            peer-group "KURUMI-V6"
        }
        neighbor fd7e:bc2d:5f4a:100::26 {
            peer-group "KURUMI-V6"
        }
        neighbor fd7e:bc2d:5f4a:100::101 {
            peer-group "KURUMI-V6"
        }
        peer-group BISCUIT-V6 {
            address-family {
                ipv6-unicast {
                    maximum-prefix "64"
                    route-map {
                        export "CILIUM-OUT"
                        import "BISCUIT-V6-IN"
                    }
                }
            }
            passive
            password "{{ op://Network/vanilla/bgp_biscuit_password }}"
            remote-as "65020"
            update-source "fd7e:bc2d:5f4a:120::1"
        }
        peer-group KURUMI-API {
            address-family {
                ipv4-unicast {
                    maximum-prefix "8"
                    route-map {
                        export "CILIUM-OUT"
                        import "KURUMI-API-IN"
                    }
                }
            }
            description "kurumi kube-vip API server BGP"
            ebgp-multihop "2"
            passive
            remote-as "65011"
            update-source "192.168.0.1"
        }
        peer-group KURUMI-V6 {
            address-family {
                ipv6-unicast {
                    maximum-prefix "64"
                    prefix-list {
                        import "K8S-VIP-V6-IN"
                    }
                    route-map {
                        export "CILIUM-OUT"
                    }
                }
            }
            passive
            password "{{ op://Network/vanilla/bgp_biscuit_password }}"
            remote-as "65010"
            update-source "fd7e:bc2d:5f4a:100::1"
        }
        neighbor 192.168.120.15 {
            address-family {
                ipv4-unicast {
                    route-map {
                        export "CILIUM-OUT"
                        import "BISCUIT-IN"
                    }
                }
            }
            description "eclair backup Service"
            passive
            password "{{ op://Network/vanilla/bgp_biscuit_password }}"
            remote-as "65020"
        }
        neighbor 192.168.252.2 {
            address-family {
                ipv4-unicast {
                    route-map {
                        export "IX-MAPE-OUT"
                        import "IX-MAPE-IN"
                    }
                }
            }
            description "IX2215 MAP-E"
            remote-as "65002"
            update-source "192.168.252.1"
        }
        parameters {
            router-id "192.168.252.1"
        }
        peer-group CILIUM {
            address-family {
                ipv4-unicast {
                    maximum-prefix "64"
                    route-map {
                        export "CILIUM-OUT"
                        import "CILIUM-IN"
                    }
                }
            }
            description "Cilium LoadBalancer IP + kurumi Talos fabric BGP"
            password "{{ op://Network/vanilla/bgp_biscuit_password }}"
            remote-as "65010"
        }
        system-as "65001"
        timers {
            holdtime "9"
            keepalive "3"
        }
    }
    static {
        route6 fd7e:bc2d:5f4a:1100::/64 {
            next-hop fd7e:bc2d:5f4a:100::19 {
            }
        }
        route6 fd7e:bc2d:5f4a:1102::/64 {
            next-hop fd7e:bc2d:5f4a:100::26 {
            }
        }
        route6 fd7e:bc2d:5f4a:1103::/64 {
            next-hop fd7e:bc2d:5f4a:100::101 {
            }
        }
        route6 fd7e:bc2d:5f4a:1104::/64 {
            next-hop fd7e:bc2d:5f4a:199::2 {
            }
        }
        route6 fd7e:bc2d:5f4a:1300::/64 {
            blackhole {
                distance "254"
            }
        }
        route6 fd7e:bc2d:5f4a:2300::/64 {
            blackhole {
                distance "254"
            }
        }
        route 0.0.0.0/0 {
            interface tun0 {
            }
        }
        route 10.244.0.0/24 {
            next-hop 192.168.0.19 {
            }
        }
        route 10.244.2.0/24 {
            next-hop 192.168.0.26 {
            }
        }
        route 10.244.3.0/24 {
            next-hop 192.168.0.101 {
            }
        }
        route 10.244.4.0/24 {
            next-hop 192.168.199.2 {
            }
        }
        route 192.168.13.19/32 {
            next-hop 192.168.0.19 {
            }
        }
        route 192.168.13.25/32 {
            next-hop 192.168.0.25 {
            }
        }
        route 192.168.13.26/32 {
            next-hop 192.168.0.26 {
            }
        }
        route 192.168.16.0/24 {
            blackhole {
                distance "254"
            }
        }
        table 100 {
            route 0.0.0.0/0 {
                interface tun0 {
                }
            }
        }
        table 200 {
            route 0.0.0.0/0 {
                interface tun0 {
                    distance "200"
                }
            }
        }
    }
}
service {
    dhcp-server {
        shared-network-name management {
            authoritative
            option {
                default-router "192.168.4.1"
                name-server "192.168.4.1"
            }
            subnet 192.168.4.0/24 {
                range 0 {
                    start "192.168.4.100"
                    stop "192.168.4.254"
                }
                static-mapping rusk-ilo {
                    ip-address "192.168.4.101"
                    mac "{{ op://Network/vanilla/dhcp_mac_rusk_ilo }}"
                }
                subnet-id "10"
            }
        }
        shared-network-name server {
            authoritative
            option {
                default-router "192.168.0.1"
                name-server "192.168.0.1"
            }
            subnet 192.168.0.0/24 {
                ignore-client-id
                range 0 {
                    start "192.168.0.100"
                    stop "192.168.0.254"
                }
                static-mapping cake {
                    ip-address "192.168.0.25"
                    mac "{{ op://Network/vanilla/dhcp_mac_cake }}"
                }
                static-mapping hotate {
                    ip-address "192.168.0.26"
                    mac "{{ op://Network/vanilla/dhcp_mac_hotate }}"
                }
                static-mapping lemon {
                    ip-address "192.168.0.19"
                    mac "{{ op://Network/vanilla/dhcp_mac_lemon }}"
                }
                static-mapping rusk {
                    ip-address "192.168.0.101"
                    mac "{{ op://Network/vanilla/dhcp_mac_rusk }}"
                }
                static-mapping server-reserved-15 {
                    ip-address "192.168.0.15"
                    mac "{{ op://Network/vanilla/dhcp_mac_server_reserved_15 }}"
                }
                subnet-id "100"
            }
        }
        shared-network-name user {
            authoritative
            option {
                default-router "192.168.100.1"
                name-server "192.168.100.1"
            }
            subnet 192.168.100.0/24 {
                range 0 {
                    start "192.168.100.100"
                    stop "192.168.100.254"
                }
                static-mapping mac {
                    ip-address "192.168.100.7"
                    mac "{{ op://Network/vanilla/dhcp_mac_user_mac }}"
                }
                static-mapping mac-mlo {
                    ip-address "192.168.100.6"
                    mac "{{ op://Network/vanilla/dhcp_mac_user_mac_mlo }}"
                }
                static-mapping user-trusted-4 {
                    ip-address "192.168.100.4"
                    mac "{{ op://Network/vanilla/dhcp_mac_user_trusted_4 }}"
                }
                static-mapping user-trusted-11 {
                    ip-address "192.168.100.11"
                    mac "{{ op://Network/vanilla/dhcp_mac_user_trusted_11 }}"
                }
                subnet-id "200"
            }
        }
    }
    dns {
        forwarding {
            allow-from "192.168.0.0/24"
            allow-from "192.168.100.0/24"
            allow-from "fd7e:bc2d:5f4a:100::/64"
            allow-from "fd7e:bc2d:5f4a:200::/64"
            allow-from "192.168.199.0/30"
            allow-from "fd7e:bc2d:5f4a:199::/64"
            allow-from "127.0.0.0/8"
            authoritative-domain {{ op://Network/vanilla/dns_authoritative_domain }} {
                records {
                    a @ {
                        address "192.168.110.14"
                        ttl "60"
                    }
                }
            }
            domain {{ op://Network/vanilla/dns_domain }} {
                name-server 192.168.12.135 {
                }
            }
            listen-address "192.168.0.1"
            listen-address "192.168.100.1"
            listen-address "fd7e:bc2d:5f4a:100::1"
            listen-address "fd7e:bc2d:5f4a:200::1"
            listen-address "127.0.0.1"
            name-server {{ op://Network/vanilla/dns_public_ipv4_primary }} {
            }
            name-server {{ op://Network/vanilla/dns_public_ipv4_secondary }} {
            }
            name-server {{ op://Network/vanilla/dns_public_ipv6_primary }} {
            }
            name-server {{ op://Network/vanilla/dns_public_ipv6_secondary }} {
            }
        }
    }
    monitoring {
        telegraf {
            prometheus-client {
                listen-address "192.168.0.1"
                port "9273"
            }
        }
    }
    ntp {
        allow-client {
            address "127.0.0.0/8"
            address "169.254.0.0/16"
            address "10.0.0.0/8"
            address "172.16.0.0/12"
            address "192.168.0.0/16"
            address "::1/128"
            address "fe80::/10"
            address "fc00::/7"
        }
        server {{ op://Network/vanilla/ntp_server }} {
        }
        server {{ op://Network/vanilla/ntp_host_1 }} {
        }
        server {{ op://Network/vanilla/ntp_host_2 }} {
        }
        server {{ op://Network/vanilla/ntp_host_3 }} {
        }
    }
    router-advert {
        interface eth0.100 {
            name-server "fd7e:bc2d:5f4a:100::1"
            prefix ::/64 {
            }
            prefix fd7e:bc2d:5f4a:100::/64 {
            }
        }
        interface eth0.200 {
            name-server "fd7e:bc2d:5f4a:200::1"
            prefix ::/64 {
            }
            prefix fd7e:bc2d:5f4a:200::/64 {
            }
        }
        interface eth0.251 {
            prefix ::/64 {
            }
        }
    }
    ssh {
        disable-password-authentication
        listen-address "192.168.4.1"
        port "22"
    }
}
system {
    config-management {
        commit-revisions "100"
    }
    console {
        device ttyS0 {
            speed "115200"
        }
    }
    host-name "vanilla"
    login {
        user vyos {
            authentication {
                encrypted-password "{{ op://Network/vanilla/login_password_hash }}"
                plaintext-password ""
                public-keys default {
                    key "{{ op://Network/vanilla/ssh_public_key }}"
                    type "ssh-ed25519"
                }
            }
        }
    }
    name-server "192.168.12.135"
    name-server "{{ op://Network/vanilla/dns_public_ipv4_secondary }}"
    static-host-mapping {
        host-name cheese {
            inet "192.168.110.14"
            inet "fd7e:bc2d:5f4a:110::14"
        }
        host-name eclair {
            inet "192.168.120.15"
            inet "fd7e:bc2d:5f4a:120::15"
        }
    }
    option {
        reboot-on-upgrade-failure "5"
    }
    sflow {
        agent-address "192.168.0.1"
        interface "eth0.10"
        interface "eth0.100"
        interface "eth0.200"
        polling "10"
        sampling-rate "64"
        server 192.168.0.25 {
            port "6343"
        }
    }
    syslog {
        local {
            facility all {
                level "info"
            }
            facility local7 {
                level "debug"
            }
        }
        remote 192.168.12.136 {
            facility all {
                level "info"
            }
            format {
                include-timezone
            }
            port "514"
            protocol "udp"
            source-address "192.168.0.1"
        }
    }
    task-scheduler {
        task v6plus-prefix-watch {
            executable {
                path "/config/scripts/v6plus-prefix-watch.sh"
            }
            interval "5m"
        }
    }
    time-zone "Asia/Tokyo"
}


// Warning: Do not remove the following line.
// vyos-config-version: "{{ op://Network/vanilla/config_version }}"
