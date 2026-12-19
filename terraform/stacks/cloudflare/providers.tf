terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.30.0"
    }
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.5.0"
    }
  }
}

provider "onepassword" {}

variable "terraform_vault" {
  type    = string
  default = "njb3qyszkfycix7uosokugaviu"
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
