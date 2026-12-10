locals {
  passwords = {
    "agr-database-password"            = { length = 48, version = 1 }
    "agr-gateway-token"                = { length = 64, version = 1 }
    "agr-learning-admin-gateway-token" = { length = 64, version = 1 }
    "agr-redis-password"               = { length = 48, version = 1 }
  }
}

ephemeral "random_password" "runtime" {
  for_each = local.passwords
  length   = each.value.length
  special  = false
}

resource "onepassword_item" "password" {
  for_each            = local.passwords
  vault               = var.onepassword_vault
  title               = "terraform-runtime-${each.key}"
  category            = "password"
  password_wo         = ephemeral.random_password.runtime[each.key].result
  password_wo_version = each.value.version

  lifecycle {
    prevent_destroy = true
  }
}
