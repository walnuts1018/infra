resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-dependency-track"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "dependency-track-client-id" = { type = "STRING", value = local.dependency_track_oidc_client_id }
        "dependency-track-oidc-group" = { type = "STRING", value = local.dependency_track_oidc_group }
      }
    }
  }
}
