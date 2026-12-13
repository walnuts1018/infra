variable "cluster_name" {
  type = string
}

variable "cluster_endpoint" {
  type = string
}

variable "bootstrap_node" {
  type = string
}

variable "talos_version" {
  type = string
}

variable "config_version" {
  type = string
}

variable "kubernetes_version" {
  type = string
}

variable "nodes" {
  type = map(object({
    address        = string
    role           = string
    disk_wwid      = string
    extensions     = optional(list(string), [])
    secure_boot    = optional(bool, false)
    config_patches = list(string)
  }))
}

variable "drain_on_upgrade" {
  type    = bool
  default = true
}
