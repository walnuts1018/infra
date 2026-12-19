terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "8.7.0"
    }
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "3.9.1"
    }
    restapi = {
      source  = "Mastercard/restapi"
      version = "3.0.1"
    }
    zitadel = {
      source  = "zitadel/zitadel"
      version = "3.8.8"
    }
  }
}

provider "onepassword" {}

variable "onepassword_vault" {
  type    = string
  default = "minkdglb4cfiuu6e3aixrukhba"
}

ephemeral "onepassword_item" "zitadel_profile" {
  vault = "njb3qyszkfycix7uosokugaviu"
  title = "opentofu-zitadel-profile"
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
