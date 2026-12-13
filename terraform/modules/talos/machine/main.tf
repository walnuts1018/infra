terraform {
  required_providers {
    talos = {
      source = "siderolabs/talos"
    }
  }
}

variable "machine" {
  type = object({
    address = string
    client_configuration = object({
      ca_certificate     = string
      client_certificate = string
      client_key         = string
    })
    machine_configuration = string
    image                 = string
    drain_on_upgrade      = bool
  })
}

variable "kubeconfig" {
  type      = string
  ephemeral = true
  sensitive = true
}

resource "talos_machine" "this" {
  node                            = var.machine.address
  client_configuration            = var.machine.client_configuration
  machine_configuration_wo        = var.machine.machine_configuration
  image                           = var.machine.image
  drain_on_upgrade                = var.machine.drain_on_upgrade
  kubeconfig_wo                   = var.kubeconfig
  ignore_kubernetes_upgrade_drift = true

  lifecycle {
    prevent_destroy = true
  }
}
