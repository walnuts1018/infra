resource "onepassword_item" "backup" {
  vault    = var.onepassword_vault
  title    = "terraform-b2"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "b2-application-key" = { type = "CONCEALED", value = b2_application_key.minio_biscuit_backup.application_key }
        "b2-application-key-id" = { type = "STRING", value = b2_application_key.minio_biscuit_backup.application_key_id }
      }
    }
  }
}
