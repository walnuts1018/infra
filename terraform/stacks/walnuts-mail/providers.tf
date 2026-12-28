terraform {
  required_providers {
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.5.0"
    }
    zitadel = {
      source  = "zitadel/zitadel"
      version = "3.8.8"
    }
  }
}

provider "onepassword" {}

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

variable "zitadel_org_id" {
  type        = string
  description = "ZITADEL Organization ID for walnuts.dev"
}
