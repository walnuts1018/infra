{ pkgs, ... }:
{
  networking = {
    hostName = "cheese";
    useDHCP = false;
    usePredictableInterfaceNames = false;
    interfaces.eth0.ipv4.addresses = [
      { address = "192.168.0.14"; prefixLength = 24; }
    ];
    defaultGateway = { address = "192.168.0.1"; interface = "eth0"; };
    nameservers = [ "192.168.0.1" ];

    nftables = {
      enable = true;
      tables.berry = {
        family = "inet";
        content = ''
          chain before_dnat {
            type filter hook prerouting priority -110; policy accept;
            iifname "eth0" tcp dport { 30443, 30444 } meta nfproto ipv6 drop
            iifname "eth0" tcp dport 30443 ip saddr != { 192.168.0.15, 192.168.0.19, 192.168.0.25, 192.168.0.26, 192.168.0.101 } drop
            iifname "eth0" tcp dport 30444 ip saddr != { 192.168.0.19, 192.168.0.25, 192.168.0.26, 192.168.0.101 } drop
          }
        '';
      };
    };
    firewall = {
      enable = true;
      trustedInterfaces = [ "cni0" "flannel.1" ];
      extraInputRules = ''
        iifname "eth0" ip saddr { 192.168.100.4, 192.168.100.6, 192.168.100.7, 192.168.100.11, 192.168.20.2 } tcp dport { 22, 6443 } accept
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

  boot.kernelParams = [ "cgroup_enable=memory" "cgroup_memory=1" ];
  services.k3s = {
    enable = true;
    role = "server";
    package = pkgs.k3s_1_35;
    configPath = ./k3s.yaml;
  };

  boot.loader.generic-extlinux-compatible.configurationLimit = 5;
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
