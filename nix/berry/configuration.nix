{ config, lib, pkgs, ... }:
{
  networking.hostName = "cheese";
  networking.useDHCP = true;
  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ 22 6443 30443 ];
    trustedInterfaces = [ "cni0" "flannel.1" ];
  };

  services.openssh = {
    enable = true;
    authorizedKeysFiles = lib.mkForce [ "/var/lib/berry/authorized_keys/%u" ];
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "prohibit-password";
    };
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/berry/authorized_keys 0700 root root -"
  ];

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
  environment.systemPackages = [ pkgs.git ];
  system.stateVersion = "26.11";
}
