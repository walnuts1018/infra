locals {
  inventory = nonsensitive({
    for name, node in var.nodes : name => {
      address         = node.address
      link            = node.link
      ula             = coalesce(node.ula, "fd7e:bc2d:5f4a:100::${split(".", node.address)[3]}")
      role            = node.role
      disk_wwid       = node.disk_wwid
      disk_size_bytes = node.disk_size_bytes
      extensions      = node.extensions
      kernel_args     = node.kernel_args
      secure_boot     = node.secure_boot
    }
  })
  reservations = {
    for name, node in local.inventory : name => (
      node.role == "controlplane" ?
      { cpu = "250m", memory = "512Mi", "ephemeral-storage" = "1Gi" } :
      { cpu = "200m", memory = "256Mi", "ephemeral-storage" = "1Gi" }
    )
  }
  control_planes = { for name, node in local.inventory : name => node.address if node.role == "controlplane" }
  primary        = one([for name, address in local.control_planes : name if address == var.bootstrap_node])
  peers          = sort(tolist(setsubtract(keys(local.control_planes), [local.primary])))
  workers        = toset([for name, node in local.inventory : name if node.role == "worker"])
}

resource "talos_machine_secrets" "this" {
  talos_version = var.config_version

  lifecycle {
    prevent_destroy = true
    precondition {
      condition     = contains([1, 3], length(local.control_planes)) && local.primary != null
      error_message = "Use one or three control planes and select a control plane IP for bootstrap."
    }
  }
}

resource "talos_image_factory_schematic" "node" {
  for_each = local.inventory

  schematic = yamlencode({
    customization = merge(
      {
        systemExtensions = {
          officialExtensions = each.value.extensions
        }
      },
      length(each.value.kernel_args) > 0 ? { extraKernelArgs = each.value.kernel_args } : {},
    )
  })
}

data "talos_image_factory_urls" "node" {
  for_each = local.inventory

  platform      = "metal"
  architecture  = "amd64"
  schematic_id  = talos_image_factory_schematic.node[each.key].id
  talos_version = var.talos_version
}

locals {
  installers = {
    for name, image in data.talos_image_factory_urls.node :
    name => local.inventory[name].secure_boot ? image.urls.installer_secureboot : image.urls.installer
  }
  disk_selectors = {
    for name, node in local.inventory : name => join(" && ", compact([
      "!disk.readonly",
      "disk.wwid == ${jsonencode(node.disk_wwid)}",
      node.disk_size_bytes == null ? null : "disk.size == ${node.disk_size_bytes}u",
    ]))
  }
}

data "talos_machine_configuration" "node" {
  for_each = local.inventory

  cluster_name       = var.cluster_name
  cluster_endpoint   = var.cluster_endpoint
  machine_type       = each.value.role
  machine_secrets    = talos_machine_secrets.this.machine_secrets
  talos_version      = var.config_version
  kubernetes_version = var.kubernetes_version

  config_patches = concat([
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "UnattendedInstallConfig"
      installer  = { image = local.installers[each.key] }
      provisioning = {
        diskSelector = { match = local.disk_selectors[each.key] }
        wipe         = false
      }
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "HostnameConfig"
      auto       = { "$patch" = "delete" }
      hostname   = each.key
    }),
    yamlencode({
      apiVersion           = "v1alpha1"
      kind                 = "KubeNetworkConfig"
      podSubnets           = var.pod_subnets
      serviceSubnets       = var.service_subnets
      nodeCIDRMaskSizeIPv6 = 64
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "LinkConfig"
      name       = each.value.link
      up         = true
      addresses  = [{ address = "${each.value.ula}/64" }]
    }),
    yamlencode({
      apiVersion     = "v1alpha1"
      kind           = "DHCPv4Config"
      name           = each.value.link
      ignoreHostname = true
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeNodeConfig"
      nodeIP     = { validSubnets = ["${each.value.address}/32", "${each.value.ula}/128"] }
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeletConfig"
      config = {
        serverTLSBootstrap          = true
        systemReserved              = local.reservations[each.key]
        kubeReserved                = local.reservations[each.key]
        imageGCHighThresholdPercent = 80
        imageGCLowThresholdPercent  = 70
        containerLogMaxSize         = "10Mi"
        containerLogMaxFiles        = 3
        evictionHard = {
          "memory.available"   = "512Mi"
          "nodefs.available"   = "10%"
          "imagefs.available"  = "10%"
          "nodefs.inodesFree"  = "5%"
          "imagefs.inodesFree" = "5%"
        }
      }
    }),
    ], each.value.role == "controlplane" ? [
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeNodeConfig"
      labels     = { "$patch" = "delete" }
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeNodeConfig"
      labels     = { "node-role.kubernetes.io/control-plane" = "" }
    }),
  ] : [], var.nodes[each.key].config_patches)
}

data "talos_client_configuration" "this" {
  cluster_name         = var.cluster_name
  client_configuration = talos_machine_secrets.this.client_configuration
  endpoints            = values(local.control_planes)
  nodes                = [var.bootstrap_node]
}
