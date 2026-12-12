variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

data "onepassword_item" "existing_oidc_secrets" {
  vault = var.onepassword_vault
  title = "terraform-external-secrets"
}

locals {
  existing_oidc_client_secrets = {
    for field in flatten([
      for section in data.onepassword_item.existing_oidc_secrets.section : section.field
    ]) : field.label => field.value
  }
}
