locals {
  service_project_ids = {
    existing = google_project.existing.project_id
  }

  common_enabled_services = toset(jsondecode(file("${path.module}/../../google-common-services.json")))

  project_enabled_services = {
    existing = local.common_enabled_services
  }

  current_project_services = {
    for service in flatten([
      for project_key, project_id in local.service_project_ids : [
        for api in local.project_enabled_services[project_key] : {
          key     = "${project_key}/${api}"
          project = project_id
          service = api
        }
      ]
    ]) : service.key => service
  }
}

resource "google_project_service" "wif" {
  for_each = toset([
    "cloudresourcemanager.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "sts.googleapis.com",
  ])

  project            = google_project.existing.project_id
  service            = each.value
  disable_on_destroy = false
}

resource "google_project_service" "currently_enabled" {
  for_each = local.current_project_services

  project            = each.value.project
  service            = each.value.service
  disable_on_destroy = false
}

resource "google_project_service" "health" {
  project            = google_project.health_connect.project_id
  service            = "health.googleapis.com"
  disable_on_destroy = false
}

import {
  for_each = local.current_project_services

  to = google_project_service.currently_enabled[each.key]
  id = "${each.value.project}/${each.value.service}"
}
