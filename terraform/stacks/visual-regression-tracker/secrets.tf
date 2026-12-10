locals {
  passwords = {
    "visual-regression-tracker-admin-password" = { length = 24, version = 1 }
    "visual-regression-tracker-jwt-secret"     = { length = 32, version = 1 }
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
