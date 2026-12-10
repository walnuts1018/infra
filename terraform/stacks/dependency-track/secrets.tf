locals {
  passwords = {
    "dependency-track-admin-password"    = { length = 48, version = 1 }
    "dependency-track-database-password" = { length = 48, version = 1 }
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
