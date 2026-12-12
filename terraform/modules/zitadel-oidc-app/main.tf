terraform {
  required_providers {
    onepassword = {
      source = "1Password/onepassword"
    }
    zitadel = {
      source = "zitadel/zitadel"
    }
  }
}

variable "org_id" {
  type = string
}

variable "vault" {
  type = string
}

variable "app" {
  type = object({
    name                        = string
    project_name                = string
    redirect_uris               = list(string)
    logout_redirect_uris        = list(string)
    secret_name                 = string
    field_prefix                = optional(string)
    project_role_assertion      = optional(bool, false)
    project_role_check          = optional(bool, false)
    access_token_role_assertion = optional(bool, false)
    id_token_role_assertion     = optional(bool, false)
    id_token_userinfo_assertion = optional(bool, false)
    role = optional(object({
      key          = string
      display_name = string
      user_id      = string
    }))
  })
}

variable "legacy_secrets" {
  type      = list(string)
  sensitive = true
  default   = []
}

locals {
  field_prefix = coalesce(var.app.field_prefix, var.app.secret_name)
}

resource "zitadel_project" "this" {
  org_id                 = var.org_id
  name                   = var.app.project_name
  project_role_assertion = var.app.project_role_assertion
  project_role_check     = var.app.project_role_check
}

resource "zitadel_project_role" "this" {
  count        = var.app.role == null ? 0 : 1
  org_id       = var.org_id
  project_id   = zitadel_project.this.id
  role_key     = var.app.role.key
  display_name = var.app.role.display_name
}

resource "zitadel_application_oidc" "this" {
  org_id                      = var.org_id
  project_id                  = zitadel_project.this.id
  name                        = var.app.name
  redirect_uris               = var.app.redirect_uris
  post_logout_redirect_uris   = var.app.logout_redirect_uris
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = var.app.access_token_role_assertion
  id_token_role_assertion     = var.app.id_token_role_assertion
  id_token_userinfo_assertion = var.app.id_token_userinfo_assertion
}

resource "zitadel_user_grant" "this" {
  count      = var.app.role == null ? 0 : 1
  org_id     = var.org_id
  project_id = zitadel_project.this.id
  user_id    = var.app.role.user_id
  role_keys  = [zitadel_project_role.this[0].role_key]
}

resource "onepassword_item" "this" {
  vault    = var.vault
  title    = "terraform-oidc-${var.app.secret_name}"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "${local.field_prefix}-client-id"     = { type = "STRING", value = nonsensitive(zitadel_application_oidc.this.client_id) }
        "${local.field_prefix}-client-secret" = { type = "CONCEALED", value = coalesce(try(zitadel_application_oidc.this.client_secret, null), var.legacy_secrets...) }
      }
    }
  }
}

output "client_id" {
  value = nonsensitive(zitadel_application_oidc.this.client_id)
}

output "project_id" {
  value = zitadel_project.this.id
}
