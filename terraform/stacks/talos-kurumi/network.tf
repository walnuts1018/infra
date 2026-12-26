variable "server_macs" {
  type = object({
    cake   = string
    hotate = string
    lemon  = string
    rusk   = string
  })
  sensitive = true
  nullable  = false
  validation {
    condition = length(distinct(values(var.server_macs))) == 4 && alltrue([
      for mac in values(var.server_macs) : can(regex("^([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$", mac))
    ])
    error_message = "Use the four distinct server VLAN NIC MACs from the DHCP reservations."
  }
}

locals {
  server_links = {
    for name, mac in var.server_macs : name => yamlencode({
      apiVersion = "v1alpha1"
      kind       = "LinkAliasConfig"
      name       = "server"
      selector   = { match = "mac(link.permanent_addr) == ${jsonencode(lower(mac))}" }
    })
  }
}
