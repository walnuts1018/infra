module "talos" {
  source = "../../modules/talos"

  cluster_name       = "biscuit"
  pod_subnets        = ["10.245.0.0/16", "fd7e:bc2d:5f4a:2100::/56"]
  service_subnets    = ["10.112.0.0/16", "fd7e:bc2d:5f4a:2200::/112"]
  cluster_endpoint   = "https://192.168.0.15:6443"
  bootstrap_node     = "192.168.0.15"
  talos_version      = "v1.14.8"
  config_version     = "v1.14.0"
  kubernetes_version = "v1.37.1"
  drain_on_upgrade   = false

  nodes = {
    eclair = {
      address         = "192.168.0.15"
      link            = "eno1"
      role            = "controlplane"
      disk_size_bytes = 240057409536
      disk_wwid       = "t10.ATA     ADATA SU650                             38F8079715D100008282"
      config_patches  = [file("${path.module}/patches/eclair.yaml")]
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
