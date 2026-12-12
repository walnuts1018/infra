terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.28.0"
    }
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.3.1"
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
  title = "cloudflare-runner"
}

provider "cloudflare" {
  api_token = ephemeral.onepassword_item.cloudflare.credential
}
