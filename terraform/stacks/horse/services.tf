locals {
  service_project_ids = {
    gemini_free = google_project.gemini_free.project_id
    gemini_paid = google_project.gemini_paid.project_id
  }

  common_enabled_services = toset(jsondecode(file("${path.module}/../../google-common-services.json")))

  project_enabled_services = {
    gemini_free = setunion(local.common_enabled_services, toset([
      "apptopology.googleapis.com",
      "cloudresourcemanager.googleapis.com",
      "cloudbilling.googleapis.com",
    ]))
    gemini_paid = setunion(local.common_enabled_services, toset([
      "apptopology.googleapis.com",
    ]))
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

resource "google_project_service" "currently_enabled" {
  for_each = local.current_project_services

  project            = each.value.project
  service            = each.value.service
  disable_on_destroy = false
}

import {
  for_each = local.current_project_services

  to = google_project_service.currently_enabled[each.key]
  id = "${each.value.project}/${each.value.service}"
}

import {
  to = google_project_service.gemini_free_iam_api
  id = "walnuts-horse-gemini-free/iam.googleapis.com"
}

import {
  to = google_project_service.gemini_free_iamcredentials_api
  id = "walnuts-horse-gemini-free/iamcredentials.googleapis.com"
}

import {
  to = google_project_service.gemini_free_sts_api
  id = "walnuts-horse-gemini-free/sts.googleapis.com"
}
