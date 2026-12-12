terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.30.0"
    }
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.4.0"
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

ephemeral "onepassword_item" "cloudflare" {
  vault = var.terraform_vault
  title = "cloudflare"
}

provider "cloudflare" {
  api_token = one(flatten([
    for section in ephemeral.onepassword_item.cloudflare.section : [
      for field in section.field : field.value
      if field.label == "credential"
    ]
  ]))
}
