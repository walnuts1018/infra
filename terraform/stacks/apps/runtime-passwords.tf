locals {
  passwords = {
    "agr-database-password"                    = { version = 1 }
    "agr-gateway-token"                        = { version = 1 }
    "agr-learning-admin-gateway-token"         = { version = 1 }
    "agr-redis-password"                       = { version = 1 }
    "argo-workflows-database-password"         = { version = 1 }
    "beast-database-password"                  = { version = 1 }
    "coder-database-password"                  = { version = 1 }
    "mcl-playground-database-password"         = { version = 1 }
    "penpot-database-password"                 = { version = 1 }
    "penpot-redis-password"                    = { version = 1 }
    "picca-dev-rabbitmq-password"              = { version = 1 }
    "picca-dev-redis-password"                 = { version = 1 }
    "picca-rabbitmq-password"                  = { version = 1 }
    "picca-redis-password"                     = { version = 1 }
    "visual-regression-tracker-admin-password" = { version = 1 }
    "visual-regression-tracker-jwt-secret"     = { version = 1 }
  }
}

ephemeral "onepassword_item" "existing_runtime_secrets" {
  vault = var.onepassword_vault
  title = "terraform-external-secrets"
}

locals {
  existing_runtime_passwords = {
    for field in flatten([
      for section in ephemeral.onepassword_item.existing_runtime_secrets.section : section.field
    ]) : field.label => field.value
  }
}

resource "onepassword_item" "password" {
  for_each            = local.passwords
  vault               = var.onepassword_vault
  title               = "terraform-runtime-${each.key}"
  category            = "password"
  password_wo         = local.existing_runtime_passwords[each.key]
  password_wo_version = each.value.version

  lifecycle {
    prevent_destroy = true
  }
}

locals {
  generated_passwords = {
    "mcl-playground-redis-password" = { version = 1 }
  }
}

ephemeral "random_bytes" "generated_password" {
  for_each = local.generated_passwords
  length   = 32
}

resource "onepassword_item" "generated_password" {
  for_each            = local.generated_passwords
  vault               = var.onepassword_vault
  title               = "terraform-runtime-${each.key}"
  category            = "password"
  password_wo         = ephemeral.random_bytes.generated_password[each.key].hex
  password_wo_version = each.value.version

  lifecycle {
    prevent_destroy = true
  }
}

moved {
  from = onepassword_item.password["dependency-track-database-password"]
  to   = onepassword_item.removed_password["dependency-track-database-password"]
}

moved {
  from = onepassword_item.password["dependency-track-admin-password"]
  to   = onepassword_item.removed_password["dependency-track-admin-password"]
}

removed {
  from = onepassword_item.removed_password

  lifecycle {
    destroy = false
  }
}
