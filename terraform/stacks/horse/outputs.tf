output "gemini_free_api_key" {
  value     = google_apikeys_key.gemini_free.key_string
  sensitive = true
}

output "gemini_paid_api_key" {
  value     = google_apikeys_key.gemini_paid.key_string
  sensitive = true
}

output "gemini_free_project_id" { value = google_project.gemini_free.project_id }
output "gemini_paid_project_id" { value = google_project.gemini_paid.project_id }
