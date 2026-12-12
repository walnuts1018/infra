terraform {
  required_providers {
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.4.0"
    }
    zitadel = {
      source  = "zitadel/zitadel"
      version = "3.8.8"
    }
  }
}

variable "onepassword_service_account_token" {
  type      = string
  sensitive = true
  ephemeral = true
}

provider "onepassword" {
  service_account_token = var.onepassword_service_account_token
}

variable "terraform_vault" {
  type = string
}

variable "onepassword_vault" {
  type = string
}

ephemeral "onepassword_item" "zitadel" {
  vault = var.terraform_vault
  title = "zitadel"
}

provider "zitadel" {
  domain           = "auth.walnuts.dev"
  insecure         = false
  port             = "443"
  jwt_profile_json = ephemeral.onepassword_item.zitadel.note_value
}
