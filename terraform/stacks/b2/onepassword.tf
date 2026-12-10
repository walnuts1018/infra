terraform {
  required_providers {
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

resource "onepassword_item" "backup" {
  vault    = var.onepassword_vault
  title    = "terraform-b2"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "b2-application-key" = { type = "CONCEALED", value = module.b2.application_key.application_key }
        "b2-application-key-id" = { type = "STRING", value = module.b2.application_key.application_key_id }
      }
    }
  }
}
