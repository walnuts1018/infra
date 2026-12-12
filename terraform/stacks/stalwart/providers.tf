terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.69.1"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.28.0"
    }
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

provider "onepassword" {}

variable "terraform_vault" {
  type    = string
  default = "njb3qyszkfycix7uosokugaviu"
}

variable "onepassword_vault" {
  type    = string
  default = "minkdglb4cfiuu6e3aixrukhba"
}

ephemeral "onepassword_item" "zitadel_profile" {
  vault = "njb3qyszkfycix7uosokugaviu"
  title = "opentofu-zitadel-profile"
}

ephemeral "onepassword_item" "cloudflare" {
  vault = var.terraform_vault
  title = "cloudflare"
}

provider "zitadel" {
  domain           = "auth.walnuts.dev"
  insecure         = false
  port             = "443"
  jwt_profile_json = ephemeral.onepassword_item.zitadel_profile.note_value
}

data "zitadel_orgs" "organization" {
  name        = "ZITADEL"
  name_method = "TEXT_QUERY_METHOD_EQUALS"

  lifecycle {
    postcondition {
      condition     = length(self.ids) == 1
      error_message = "Expected exactly one ZITADEL organization named ZITADEL."
    }
  }
}

locals {
  zitadel_org_id         = one(data.zitadel_orgs.organization.ids)
  zitadel_human_user_ids = jsondecode(file("${path.module}/../../zitadel-users.json"))
}

provider "cloudflare" {
  api_token = one(flatten([
    for section in ephemeral.onepassword_item.cloudflare.section : [
      for field in section.field : field.value
      if field.label == "credential"
    ]
  ]))
}

provider "aws" {
  region = "ap-northeast-1"
}
