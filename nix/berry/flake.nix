{
  description = "berry management cluster";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/ff8c1669a92f2e940794464130164ea73ed8c9a6";

  outputs = { self, nixpkgs }: {
    nixosConfigurations.cheese = nixpkgs.lib.nixosSystem {
      system = "aarch64-linux";
      modules = [
        "${nixpkgs}/nixos/modules/installer/sd-card/sd-image-aarch64.nix"
        ./configuration.nix
      ];
    };
    packages.aarch64-linux.sdImage = self.nixosConfigurations.cheese.config.system.build.sdImage;
  };
}
