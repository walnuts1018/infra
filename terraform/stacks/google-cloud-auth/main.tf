terraform {
  required_providers {
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.5.0"
    }
    google = {
      source  = "registry.opentofu.org/hashicorp/google"
      version = "8.7.0"
    }
  }
}

variable "issuer_uri" {
  type = string
}

variable "jwks_json" {
  type = string
}

variable "billing_account_id" {
  type      = string
  sensitive = true
}

locals {
  runner_project_id = "walnuts-dev-498009"
  subjects = {
    google-cloud = "system:serviceaccount:terraform-runner-google-cloud:terraform-google-cloud"
  }
}

resource "google_iam_workload_identity_pool" "runner" {
  project                   = local.runner_project_id
  workload_identity_pool_id = "opentofu"
  display_name              = "OpenTofu"

  lifecycle {
    create_before_destroy = true
  }
}

resource "google_iam_workload_identity_pool_provider" "runner" {
  project                            = local.runner_project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.runner.workload_identity_pool_id
  workload_identity_pool_provider_id = "kurumi"
  attribute_mapping                  = { "google.subject" = "assertion.sub" }
  attribute_condition                = "assertion.sub in ${jsonencode(sort(values(local.subjects)))}"

  oidc {
    issuer_uri        = var.issuer_uri
    jwks_json         = var.jwks_json
    allowed_audiences = ["opentofu-google-cloud"]
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "google_service_account" "runner" {
  for_each     = local.subjects
  project      = local.runner_project_id
  account_id   = "opentofu-${each.key}"
  display_name = "OpenTofu ${each.key}"

  lifecycle {
    create_before_destroy = true
  }
}

resource "google_service_account_iam_member" "runner" {
  for_each           = local.subjects
  service_account_id = google_service_account.runner[each.key].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principal://iam.googleapis.com/${google_iam_workload_identity_pool.runner.name}/subject/${each.value}"
}

resource "google_project_iam_member" "existing_logging" {
  project = local.runner_project_id
  role    = "roles/logging.configWriter"
  member  = "serviceAccount:${google_service_account.runner["google-cloud"].email}"
}

resource "google_project_iam_member" "existing_viewer" {
  project = local.runner_project_id
  role    = "roles/viewer"
  member  = "serviceAccount:${google_service_account.runner["google-cloud"].email}"
}

resource "google_project_iam_member" "existing_service_usage" {
  project = local.runner_project_id
  role    = "roles/serviceusage.serviceUsageAdmin"
  member  = "serviceAccount:${google_service_account.runner["google-cloud"].email}"
}

locals {
  credentials_config = {
    for stack, account in google_service_account.runner : stack => {
      type                              = "external_account"
      audience                          = "//iam.googleapis.com/${google_iam_workload_identity_pool_provider.runner.name}"
      subject_token_type                = "urn:ietf:params:oauth:token-type:jwt"
      token_url                         = "https://sts.googleapis.com/v1/token"
      service_account_impersonation_url = "https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/${account.email}:generateAccessToken"
      credential_source                 = { file = "/var/run/google-identity/token" }
    }
  }
}

output "credentials_config" {
  value = local.credentials_config
}

resource "onepassword_item" "runner_credentials" {
  for_each   = local.credentials_config
  vault      = "njb3qyszkfycix7uosokugaviu"
  title      = "terraform-${each.key}-wif"
  category   = "secure_note"
  note_value = jsonencode(each.value)
}

provider "onepassword" {}
