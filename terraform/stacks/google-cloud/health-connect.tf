resource "google_project" "health_connect" {
  project_id      = "walnuts-health-connect"
  name            = "walnuts-health-connect"
  billing_account = ""
  deletion_policy = "PREVENT"
}

import {
  to = google_project.health_connect
  id = "walnuts-health-connect"
}
