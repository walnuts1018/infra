data "onepassword_vault" "network" {
  name = "Network"
}

data "onepassword_item" "vanilla" {
  vault = data.onepassword_vault.network.uuid
  title = "vanilla"
}

locals {
  vanilla_fields = {
    for field in flatten([
      for section in data.onepassword_item.vanilla.section : section.field
    ]) : field.label => field.value
  }

  server_macs = {
    cake   = local.vanilla_fields["dhcp_mac_cake"]
    hotate = local.vanilla_fields["dhcp_mac_hotate"]
    lemon  = local.vanilla_fields["dhcp_mac_lemon"]
    rusk   = local.vanilla_fields["dhcp_mac_rusk"]
  }

  server_links = {
    for name, mac in local.server_macs : name => yamlencode({
      apiVersion = "v1alpha1"
      kind       = "LinkAliasConfig"
      name       = "server"
      selector   = { match = "mac(link.permanent_addr) == ${jsonencode(lower(mac))}" }
    })
  }
}

check "server_macs" {
  assert {
    condition = length(distinct(values(local.server_macs))) == 4 && alltrue([
      for mac in values(local.server_macs) : can(regex("^([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$", mac))
    ])
    error_message = "Use the four distinct server VLAN NIC MACs from the DHCP reservations."
  }
}
