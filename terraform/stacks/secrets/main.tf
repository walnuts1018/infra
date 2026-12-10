terraform {
  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "3.9.1"
    }
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.3.1"
    }
  }
}

variable "onepassword_vault" {
  type = string
}

variable "onepassword_service_account_token" {
  type      = string
  sensitive = true
  ephemeral = true
}

provider "onepassword" {
  service_account_token = var.onepassword_service_account_token
}

locals {
  passwords = {
    "picca-redis-password"                       = { length = 32, version = 1 }
    "picca-rabbitmq-password"                    = { length = 32, version = 1 }
    "picca-dev-redis-password"                   = { length = 32, version = 1 }
    "picca-dev-rabbitmq-password"                = { length = 32, version = 1 }
    "visual-regression-tracker-jwt-secret"       = { length = 32, version = 1 }
    "visual-regression-tracker-admin-password"   = { length = 24, version = 1 }
    "dependency-track-admin-password"            = { length = 48, version = 1 }
    "dependency-track-database-password"         = { length = 48, version = 1 }
    "coder-database-password"                    = { length = 32, version = 1 }
    "beast-database-password"                    = { length = 32, version = 1 }
    "beast-rabbitmq-password"                    = { length = 32, version = 1 }
    "penpot-database-password"                   = { length = 32, version = 1 }
    "penpot-redis-password"                      = { length = 32, version = 1 }
    "horse-database-password"                    = { length = 48, version = 1 }
    "horse-rabbitmq-password"                    = { length = 48, version = 1 }
    "mcl-playground-database-password"           = { length = 48, version = 1 }
    "agr-database-password"                      = { length = 48, version = 1 }
    "agr-redis-password"                         = { length = 48, version = 1 }
    "agr-gateway-token"                          = { length = 64, version = 1 }
    "agr-learning-admin-gateway-token"           = { length = 64, version = 1 }
    "argo-workflows-database-password"           = { length = 48, version = 1 }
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
