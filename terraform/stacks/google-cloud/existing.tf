resource "google_project" "existing" {
  project_id      = "walnuts-dev-498009"
  name            = "walnuts-dev"
  billing_account = ""
  deletion_policy = "PREVENT"
}

resource "google_logging_project_bucket_config" "existing_default" {
  project          = "projects/${google_project.existing.project_id}"
  location         = "global"
  bucket_id        = "_Default"
  description      = "Default bucket"
  retention_days   = 30
  locked           = false
  enable_analytics = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_logging_project_sink" "existing_default" {
  project     = google_project.existing.project_id
  name        = "_Default"
  destination = "logging.googleapis.com/projects/walnuts-dev-498009/locations/global/buckets/_Default"
  filter      = "NOT LOG_ID(\"cloudaudit.googleapis.com/activity\") AND NOT LOG_ID(\"externalaudit.googleapis.com/activity\") AND NOT LOG_ID(\"cloudaudit.googleapis.com/system_event\") AND NOT LOG_ID(\"externalaudit.googleapis.com/system_event\") AND NOT LOG_ID(\"cloudaudit.googleapis.com/access_transparency\") AND NOT LOG_ID(\"externalaudit.googleapis.com/access_transparency\")"
  disabled    = false
}

import {
  to = google_project.existing
  id = "walnuts-dev-498009"
}

import {
  to = google_logging_project_bucket_config.existing_default
  id = "projects/walnuts-dev-498009/locations/global/buckets/_Default"
}

import {
  to = google_logging_project_sink.existing_default
  id = "projects/walnuts-dev-498009/sinks/_Default"
}
