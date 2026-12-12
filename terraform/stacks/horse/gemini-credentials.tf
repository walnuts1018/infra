resource "onepassword_item" "horse_ai" {
  vault    = var.onepassword_vault
  title    = "horse-ai"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "horse-gemini-free-api-key"    = { type = "CONCEALED", value = google_apikeys_key.gemini_free_rotated.key_string }
        "horse-gemini-paid-api-key"    = { type = "CONCEALED", value = google_apikeys_key.gemini_paid_rotated.key_string }
        "horse-gemini-free-project-id" = { type = "STRING", value = google_project.gemini_free.project_id }
        "horse-gemini-paid-project-id" = { type = "STRING", value = google_project.gemini_paid.project_id }
      }
    }
  }
}
