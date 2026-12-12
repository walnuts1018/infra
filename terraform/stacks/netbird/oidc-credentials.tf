variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

data "onepassword_item" "existing_oidc" {
  vault = var.onepassword_vault
  title = "netbird-oidc"
}

locals {
  netbird_oidc_secret = coalesce(try(local.netbird_oidc_client_secret, null), lookup(var.oidc_client_secrets, "netbird-client-secret", ""), data.onepassword_item.existing_oidc.password)
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "netbird-oidc"
  category = "login"
  username = local.netbird_oidc_client_id
  password = local.netbird_oidc_secret
}

import {
  to = onepassword_item.oidc
  id = "vaults/minkdglb4cfiuu6e3aixrukhba/items/croil45ryzzihs377b5yyslddq"
}
