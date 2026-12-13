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
      address    = "192.168.0.25"
      role       = "controlplane"
      disk_wwid  = "nvme.126f-4e4a4d333538523031353432385037304758-353132474220535344-00000001"
      extensions = local.storage_extensions
      config_patches = [
        file("${path.module}/patches/common.yaml"),
        file("${path.module}/patches/control-plane.yaml"),
        file("${path.module}/patches/cake.yaml"),
      ]
    }
    hotate = {
      address    = "192.168.0.26"
      role       = "controlplane"
      disk_wwid  = "eui.00000000000000008ce38e0300b2ecea"
      extensions = local.storage_extensions
      config_patches = [
        file("${path.module}/patches/common.yaml"),
        file("${path.module}/patches/control-plane.yaml"),
        file("${path.module}/patches/hotate.yaml"),
      ]
    }
    lemon = {
      address    = "192.168.0.19"
      role       = "controlplane"
      disk_wwid  = "eui.002538a611b7054b"
      extensions = local.storage_extensions
      config_patches = [
        file("${path.module}/patches/common.yaml"),
        file("${path.module}/patches/control-plane.yaml"),
        file("${path.module}/patches/lemon.yaml"),
      ]
    }
    rusk = {
      address    = "192.168.0.101"
      role       = "worker"
      disk_wwid  = "naa.600508b1001c135158ec5ba7ececcb97"
      extensions = local.storage_extensions
      config_patches = [
        file("${path.module}/patches/common.yaml"),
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
