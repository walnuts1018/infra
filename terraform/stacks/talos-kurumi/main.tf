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
  pod_subnets        = ["10.244.0.0/16", "fd7e:bc2d:5f4a:1100::/56"]
  service_subnets    = ["10.96.0.0/12", "fd7e:bc2d:5f4a:1200::/112"]
  cluster_endpoint   = "https://192.168.13.1:6443"
  bootstrap_node     = "192.168.0.25"
  talos_version      = "v1.14.8"
  config_version     = "v1.14.0"
  kubernetes_version = jsondecode(file("${path.module}/../../../k8s/cluster-versions.json")).kurumi

  nodes = {
    cake = {
      address         = "192.168.0.25"
      link            = "server"
      role            = "controlplane"
      disk_wwid       = "eui.00000000000000008ce38e03008e89df"
      disk_size_bytes = 1000204886016
      secure_boot     = true
      extensions = concat(local.storage_extensions, [
        "siderolabs/nonfree-kmod-nvidia-lts",
        "siderolabs/nvidia-container-toolkit-lts",
      ])
      config_patches = [
        local.server_links["cake"],
        file("${path.module}/patches/common.yaml"),
        file("${path.module}/patches/firewall.yaml"),
        file("${path.module}/patches/control-plane.yaml"),
        local.api_patches["cake"],
        templatefile("${path.module}/patches/cake.yaml.tftpl", {
          recovery = local.talos_recovery_keys.cake
        }),
        local.encryption_patches["cake"],
      ]
    }
    hotate = {
      address         = "192.168.0.26"
      link            = "server"
      role            = "controlplane"
      disk_wwid       = "eui.00000000000000008ce38e0300b2ecea"
      disk_size_bytes = 1000204886016
      secure_boot     = true
      extensions      = local.storage_extensions
      config_patches = [
        local.server_links["hotate"],
        file("${path.module}/patches/common.yaml"),
        file("${path.module}/patches/firewall.yaml"),
        file("${path.module}/patches/control-plane.yaml"),
        local.api_patches["hotate"],
        templatefile("${path.module}/patches/hotate.yaml.tftpl", {
          recovery = local.talos_recovery_keys.hotate
        }),
        local.encryption_patches["hotate"],
      ]
    }
    lemon = {
      address         = "192.168.0.19"
      link            = "server"
      role            = "controlplane"
      disk_wwid       = "eui.002538a611b7054b"
      disk_size_bytes = 512110190592
      secure_boot     = true
      extensions = concat(local.storage_extensions, [
        "siderolabs/intel-ucode",
        "siderolabs/usb-modem-drivers",
      ])
      kernel_args = [
        "usbcore.autosuspend=-1",
      ]
      config_patches = [
        local.server_links["lemon"],
        file("${path.module}/patches/common.yaml"),
        file("${path.module}/patches/firewall.yaml"),
        file("${path.module}/patches/control-plane.yaml"),
        local.api_patches["lemon"],
        templatefile("${path.module}/patches/lemon.yaml.tftpl", {
          recovery = local.talos_recovery_keys.lemon
        }),
        local.encryption_patches["lemon"],
      ]
    }
    rusk = {
      address         = "192.168.0.101"
      link            = "server"
      role            = "worker"
      disk_wwid       = "naa.600508b1001c135158ec5ba7ececcb97"
      disk_size_bytes = 107372544000
      extensions      = local.storage_extensions
      config_patches = [
        local.server_links["rusk"],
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
