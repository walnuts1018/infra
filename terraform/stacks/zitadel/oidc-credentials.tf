resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-zitadel"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "argocd-cli-client-id" = { type = "STRING", value = local.argocd_cli_client_id }
      }
    }
  }
}
