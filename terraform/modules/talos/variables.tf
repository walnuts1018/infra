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
  validation {
    condition = (
      can(regex("^v[0-9]+\\.[0-9]+\\.[0-9]+$", var.talos_version)) &&
      can(regex("^v[0-9]+\\.[0-9]+\\.[0-9]+$", var.config_version)) &&
      join(".", slice(split(".", var.talos_version), 0, 2)) == join(".", slice(split(".", var.config_version), 0, 2))
    )
    error_message = "talos_version and config_version must share the same major.minor version."
  }
}

variable "kubernetes_version" {
  type = string
}

variable "pod_subnets" {
  type = tuple([string, string])
}

variable "service_subnets" {
  type = tuple([string, string])
}

variable "nodes" {
  type = map(object({
    address         = string
    link            = string
    ula             = optional(string)
    role            = string
    disk_wwid       = string
    disk_size_bytes = optional(number)
    extensions      = optional(list(string), [])
    kernel_args     = optional(list(string), [])
    secure_boot     = optional(bool, false)
    config_patches  = list(string)
  }))
  validation {
    condition = alltrue([for node in values(var.nodes) :
      contains(["controlplane", "worker"], node.role) && can(cidrnetmask("${node.address}/32")) &&
      trimspace(node.disk_wwid) != "" && (node.disk_size_bytes == null ? true : node.disk_size_bytes > 0 && floor(node.disk_size_bytes) == node.disk_size_bytes)
    ]) && length(distinct([for node in values(var.nodes) : node.address])) == length(var.nodes)
    error_message = "Use a known role, a unique node IPv4 address, an OS disk WWID and an optional exact size in bytes."
  }
}

variable "drain_on_upgrade" {
  description = "Drain the node before a Talos upgrade. Disable it for single-node clusters, where draining would evict every workload."
  type        = bool
  default     = true
}
