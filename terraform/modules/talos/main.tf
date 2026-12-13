locals {
  control_plane_nodes = [for node in var.nodes : node.address if node.role == "controlplane"]
  installers = {
    for name, node in var.nodes : name => "factory.talos.dev/metal-installer${node.secure_boot ? "-secureboot" : ""}/${talos_image_factory_schematic.node[name].id}:${var.talos_version}"
  }
}

resource "talos_machine_secrets" "this" {
  talos_version = var.config_version

  lifecycle {
    prevent_destroy = true
  }
}

resource "talos_image_factory_schematic" "node" {
  for_each = var.nodes
  schematic = yamlencode({
    customization = {
      systemExtensions = {
        officialExtensions = each.value.extensions
      }
    }
  })
}

data "talos_machine_configuration" "node" {
  for_each = var.nodes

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
      installer = {
        image = local.installers[each.key]
      }
      provisioning = {
        diskSelector = {
          match = "!disk.readonly && disk.wwid == ${jsonencode(each.value.disk_wwid)}"
        }
        wipe = false
      }
    }),
    <<-YAML
    apiVersion: v1alpha1
    kind: HostnameConfig
    auto:
      $patch: delete
    hostname: ${each.key}
    YAML
  ], each.value.config_patches)
}

ephemeral "talos_cluster_kubeconfig" "this" {
  cluster_name    = var.cluster_name
  machine_secrets = talos_machine_secrets.this.machine_secrets
  endpoint        = var.cluster_endpoint
}

resource "talos_machine" "node" {
  for_each = var.nodes

  node                            = each.value.address
  client_configuration            = talos_machine_secrets.this.client_configuration
  machine_configuration           = data.talos_machine_configuration.node[each.key].machine_configuration
  image                           = local.installers[each.key]
  drain_on_upgrade                = var.drain_on_upgrade
  kubeconfig_wo                   = ephemeral.talos_cluster_kubeconfig.this.kubeconfig_raw
  ignore_kubernetes_upgrade_drift = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "talos_cluster" "this" {
  depends_on = [talos_machine.node]

  node                 = var.bootstrap_node
  control_plane_nodes  = local.control_plane_nodes
  client_configuration = talos_machine_secrets.this.client_configuration
  kubernetes_version   = var.kubernetes_version

  lifecycle {
    prevent_destroy = true
  }
}

data "talos_client_configuration" "this" {
  cluster_name         = var.cluster_name
  client_configuration = talos_machine_secrets.this.client_configuration
  endpoints            = local.control_plane_nodes
  nodes                = [var.bootstrap_node]
}
