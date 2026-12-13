locals {
  storage_extensions = [
    "siderolabs/drbd",
    "siderolabs/iscsi-tools",
    "siderolabs/util-linux-tools",
  ]
}

module "talos" {
  source = "../../modules/talos"

  cluster_name       = "kurumi"
  cluster_endpoint   = "https://192.168.13.1:6443"
  bootstrap_node     = "192.168.0.25"
  talos_version      = "v1.14.8"
  config_version     = "v1.14.0"
  kubernetes_version = "v1.37.1"

  nodes = {
    cake = {
      address         = "192.168.0.25"
      role            = "controlplane"
      disk_wwid       = "nvme.126f-4e4a4d333538523031353432385037304758-353132474220535344-00000001"
      disk_size_bytes = 512110190592
      secure_boot     = true
      extensions = concat(local.storage_extensions, [
        "siderolabs/nonfree-kmod-nvidia-lts",
        "siderolabs/nvidia-container-toolkit-lts",
      ])
      config_patches = [
        file("${path.module}/patches/common.yaml"),
        file("${path.module}/patches/firewall.yaml"),
        file("${path.module}/patches/control-plane.yaml"),
        local.api_patches["cake"],
        file("${path.module}/patches/cake.yaml"),
        local.encryption_patches["cake"],
      ]
    }
    hotate = {
      address         = "192.168.0.26"
      role            = "controlplane"
      disk_wwid       = "eui.00000000000000008ce38e0300b2ecea"
      disk_size_bytes = 1000204886016
      secure_boot     = true
      extensions      = local.storage_extensions
      config_patches = [
        file("${path.module}/patches/common.yaml"),
        file("${path.module}/patches/firewall.yaml"),
        file("${path.module}/patches/control-plane.yaml"),
        local.api_patches["hotate"],
        file("${path.module}/patches/hotate.yaml"),
        local.encryption_patches["hotate"],
      ]
    }
    lemon = {
      address         = "192.168.0.19"
      role            = "controlplane"
      disk_wwid       = "eui.002538a611b7054b"
      disk_size_bytes = 512110190592
      secure_boot     = true
      extensions      = local.storage_extensions
      config_patches = [
        file("${path.module}/patches/common.yaml"),
        file("${path.module}/patches/firewall.yaml"),
        file("${path.module}/patches/control-plane.yaml"),
        local.api_patches["lemon"],
        file("${path.module}/patches/lemon.yaml"),
        local.encryption_patches["lemon"],
      ]
    }
    rusk = {
      address         = "192.168.0.101"
      role            = "worker"
      disk_wwid       = "naa.600508b1001c135158ec5ba7ececcb97"
      disk_size_bytes = 107372544000
      extensions      = local.storage_extensions
      config_patches = [
        file("${path.module}/patches/common.yaml"),
        file("${path.module}/patches/firewall.yaml"),
        file("${path.module}/patches/rusk.yaml"),
      ]
    }
  }
}

output "talosconfig" {
  value     = module.talos.talosconfig
  sensitive = true
}

output "boot_iso_urls" {
  value = module.talos.boot_iso_urls
}

output "machine_configurations" {
  value     = module.talos.machine_configurations
  sensitive = true
}
