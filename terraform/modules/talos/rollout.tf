ephemeral "talos_cluster_kubeconfig" "this" {
  cluster_name    = var.cluster_name
  machine_secrets = talos_machine_secrets.this.machine_secrets
  endpoint        = var.cluster_endpoint
}

locals {
  machines = {
    for name, node in local.inventory : name => {
      address               = node.address
      client_configuration  = talos_machine_secrets.this.client_configuration
      machine_configuration = data.talos_machine_configuration.node[name].machine_configuration
      image                 = local.installers[name]
      drain_on_upgrade      = var.drain_on_upgrade
    }
  }
  drain_kubeconfig = var.drain_on_upgrade ? ephemeral.talos_cluster_kubeconfig.this.kubeconfig_raw : null
}

module "primary" {
  source = "./machine"

  machine    = local.machines[local.primary]
  kubeconfig = local.drain_kubeconfig
}

module "second" {
  source     = "./machine"
  count      = length(local.peers) == 2 ? 1 : 0
  depends_on = [module.primary]

  machine    = local.machines[local.peers[0]]
  kubeconfig = local.drain_kubeconfig
}

module "third" {
  source     = "./machine"
  count      = length(local.peers) == 2 ? 1 : 0
  depends_on = [module.second]

  machine    = local.machines[local.peers[1]]
  kubeconfig = local.drain_kubeconfig
}

module "workers" {
  source     = "./machine"
  for_each   = local.workers
  depends_on = [module.primary, module.third]

  machine    = local.machines[each.key]
  kubeconfig = local.drain_kubeconfig
}

resource "talos_cluster" "this" {
  depends_on = [module.primary, module.third, module.workers]

  node                 = var.bootstrap_node
  control_plane_nodes  = values(local.control_planes)
  client_configuration = talos_machine_secrets.this.client_configuration
  kubernetes_version   = var.kubernetes_version

  lifecycle {
    prevent_destroy = true
  }
}
