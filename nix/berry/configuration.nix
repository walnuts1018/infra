{ pkgs, ... }:
{
  networking = {
    hostName = "cheese";
    useDHCP = false;
    usePredictableInterfaceNames = false;
    interfaces.eth0.ipv4.addresses = [
      { address = "192.168.110.14"; prefixLength = 24; }
    ];
    interfaces.eth0.ipv6.addresses = [
      { address = "fd7e:bc2d:5f4a:110::14"; prefixLength = 64; }
    ];
    defaultGateway = { address = "192.168.110.1"; interface = "eth0"; };
    nameservers = [ "192.168.110.1" "fd7e:bc2d:5f4a:110::1" ];

    nftables = {
      enable = true;
      tables.berry = {
        family = "inet";
        content = ''
          set spoke_nodes_v4 {
            type ipv4_addr
            elements = { 192.168.120.15, 192.168.0.19, 192.168.0.25, 192.168.0.26, 192.168.0.101 }
          }
          set kurumi_nodes_v4 {
            type ipv4_addr
            elements = { 192.168.0.19, 192.168.0.25, 192.168.0.26, 192.168.0.101 }
          }
          set kurumi_nodes_v6 {
            type ipv6_addr
            elements = { fd7e:bc2d:5f4a:100::19, fd7e:bc2d:5f4a:100::25, fd7e:bc2d:5f4a:100::26, fd7e:bc2d:5f4a:100::101 }
          }
          chain before_dnat {
            type filter hook prerouting priority -110; policy accept;
            iifname "eth0" meta nfproto ipv6 tcp dport { 22, 6443, 30443, 30444, 30446 } drop
            iifname "eth0" tcp dport { 30443, 30444, 30445, 30446 } ip daddr != 192.168.110.14 drop
            iifname "eth0" tcp dport 30443 ip saddr != @spoke_nodes_v4 drop
            iifname "eth0" tcp dport { 30444, 30445, 30446 } ip saddr != @kurumi_nodes_v4 drop
            iifname "eth0" tcp dport 30445 ip6 daddr != fd7e:bc2d:5f4a:110::14 drop
            iifname "eth0" tcp dport 30445 ip6 saddr != @kurumi_nodes_v6 drop
          }
        '';
      };
    };
    firewall = {
      enable = true;
      trustedInterfaces = [ "cni0" "flannel.1" ];
      extraInputRules = ''
        iifname "eth0" ip saddr { 192.168.100.4, 192.168.100.6, 192.168.100.7, 192.168.20.2 } tcp dport { 22, 6443 } accept
      '';
    };
  };

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFCARCw/4dlz/+tr5o45BvEeAJDYd0lA+ntdbYgiMBdn"
  ];
  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "prohibit-password";
    };
  };

  boot.kernel.sysctl = {
    "net.ipv6.conf.all.forwarding" = 1;
    "net.ipv6.conf.eth0.accept_ra" = 2;
  };
  boot.kernelParams = [ "cgroup_enable=memory" "cgroup_memory=1" ];
  boot.initrd.availableKernelModules = [
    "pcie-brcmstb"
    "xhci-pci-renesas"
    "xhci-pci"
    "xhci-hcd"
    "uas"
    "usb-storage"
    "sd_mod"
    "usbhid"
    "ext4"
    "vc4"
  ];
  services.k3s = {
    enable = true;
    role = "server";
    package = pkgs.k3s_1_35;
    configPath = ./k3s.yaml;
  };

  boot.loader = {
    grub.enable = false;
    generic-extlinux-compatible = {
      enable = true;
      configurationLimit = 5;
    };
  };
  fileSystems = {
    "/" = {
      device = "/dev/disk/by-label/NIXOS_SD";
      fsType = "ext4";
    };
    "/boot/firmware" = {
      device = "/dev/disk/by-label/FIRMWARE";
      fsType = "vfat";
      options = [ "nofail" "noauto" ];
    };
  };
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    max-jobs = 1;
    cores = 2;
    auto-optimise-store = true;
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };
  environment.systemPackages = [ pkgs.git pkgs.sqlite ];
  system.stateVersion = "26.11";
}
