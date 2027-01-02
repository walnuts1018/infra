locals {
  passwords = {
    "agr-database-password"                    = { version = 1 }
    "argo-workflows-database-password"         = { version = 1 }
    "mcl-playground-database-password"         = { version = 1 }
    "penpot-database-password"                 = { version = 1 }
    "picca-rabbitmq-password"                  = { version = 1 }
    "visual-regression-tracker-admin-password" = { version = 1 }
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
  generated_passwords = {}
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

moved {
  from = onepassword_item.password["agr-gateway-token"]
  to   = onepassword_item.removed_password["agr-gateway-token"]
}

moved {
  from = onepassword_item.password["agr-learning-admin-gateway-token"]
  to   = onepassword_item.removed_password["agr-learning-admin-gateway-token"]
}

moved {
  from = onepassword_item.password["agr-redis-password"]
  to   = onepassword_item.removed_password["agr-redis-password"]
}

moved {
  from = onepassword_item.password["coder-database-password"]
  to   = onepassword_item.removed_password["coder-database-password"]
}

moved {
  from = onepassword_item.password["penpot-redis-password"]
  to   = onepassword_item.removed_password["penpot-redis-password"]
}

moved {
  from = onepassword_item.password["picca-dev-redis-password"]
  to   = onepassword_item.removed_password["picca-dev-redis-password"]
}

moved {
  from = onepassword_item.password["picca-redis-password"]
  to   = onepassword_item.removed_password["picca-redis-password"]
}

moved {
  from = onepassword_item.generated_password["mcl-playground-redis-password"]
  to   = onepassword_item.removed_password["mcl-playground-redis-password"]
}

moved {
  from = onepassword_item.password["beast-database-password"]
  to   = onepassword_item.removed_password["beast-database-password"]
}

moved {
  from = onepassword_item.password["picca-dev-rabbitmq-password"]
  to   = onepassword_item.removed_password["picca-dev-rabbitmq-password"]
}

moved {
  from = onepassword_item.password["visual-regression-tracker-jwt-secret"]
  to   = onepassword_item.removed_password["visual-regression-tracker-jwt-secret"]
}

removed {
  from = onepassword_item.removed_password

  lifecycle {
    destroy = false
  }
}
