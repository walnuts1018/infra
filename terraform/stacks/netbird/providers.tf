terraform {
  required_providers {
    netbird = {
      source  = "netbirdio/netbird"
      version = "0.0.11"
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

variable "zitadel_jwt_profile_json" {
  type      = string
  sensitive = true
  ephemeral = true
}

ephemeral "onepassword_item" "netbird" {
  vault = var.terraform_vault
  title = "terraform-netbird-management"
}

locals {
  netbird_credentials = {
    for field in flatten([
      for section in ephemeral.onepassword_item.netbird.section : section.field
    ]) : field.label => field.value
  }
}

provider "zitadel" {
  domain           = "auth.walnuts.dev"
  insecure         = false
  port             = "443"
  jwt_profile_json = var.zitadel_jwt_profile_json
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

provider "netbird" {
  management_url = "https://netbird.walnuts.dev"
  token          = local.netbird_credentials["token"]
}
