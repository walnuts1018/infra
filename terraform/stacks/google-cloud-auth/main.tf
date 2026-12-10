terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.0"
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
  free_project_id = "walnuts-horse-gemini-free"
  paid_project_id = "walnuts-horse-gemini-paid"
  subjects        = toset(["system:serviceaccount:terraform-runner:terraform-google-cloud", "system:serviceaccount:terraform-runner:terraform-horse"])
}

data "google_project" "free" {
  project_id = local.free_project_id
}

resource "google_iam_workload_identity_pool" "runner" {
  project                   = local.free_project_id
  workload_identity_pool_id = "opentofu"
  display_name              = "OpenTofu"
}

resource "google_iam_workload_identity_pool_provider" "runner" {
  project                            = local.free_project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.runner.workload_identity_pool_id
  workload_identity_pool_provider_id = "kurumi"
  attribute_mapping                  = { "google.subject" = "assertion.sub" }
  attribute_condition                = "assertion.sub in ${jsonencode(sort(tolist(local.subjects)))}"

  oidc {
    issuer_uri        = var.issuer_uri
    jwks_json         = var.jwks_json
    allowed_audiences = ["opentofu-google-cloud"]
  }
}

resource "google_service_account" "runner" {
  project      = local.free_project_id
  account_id   = "opentofu-runner"
  display_name = "OpenTofu runner"
}

resource "google_service_account_iam_member" "runner" {
  for_each           = local.subjects
  service_account_id = google_service_account.runner.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principal://iam.googleapis.com/${google_iam_workload_identity_pool.runner.name}/subject/${each.value}"
}

locals {
  project_roles = {
    for pair in setproduct([local.free_project_id, local.paid_project_id], ["roles/viewer", "roles/serviceusage.serviceUsageAdmin", "roles/serviceusage.apiKeysAdmin"]) :
    "${pair[0]}:${pair[1]}" => { project = pair[0], role = pair[1] }
  }
}

resource "google_project_iam_member" "runner" {
  for_each = local.project_roles
  project  = each.value.project
  role     = each.value.role
  member   = "serviceAccount:${google_service_account.runner.email}"
}

resource "google_project_iam_member" "billing_project_manager" {
  project = local.paid_project_id
  role    = "roles/billing.projectManager"
  member  = "serviceAccount:${google_service_account.runner.email}"
}

resource "google_billing_account_iam_member" "billing_user" {
  billing_account_id = var.billing_account_id
  role               = "roles/billing.user"
  member             = "serviceAccount:${google_service_account.runner.email}"
}

resource "google_project_iam_custom_role" "budget_manager" {
  project = local.paid_project_id
  role_id = "opentofuBudgetManager"
  title   = "OpenTofu budget manager"
  permissions = [
    "billing.resourcebudgets.configureSpendCap",
    "billing.resourcebudgets.read",
    "billing.resourcebudgets.write",
    "billing.resourceCosts.get",
    "resourcemanager.projects.get",
  ]
}

resource "google_project_iam_member" "budget_manager" {
  project = local.paid_project_id
  role    = google_project_iam_custom_role.budget_manager.name
  member  = "serviceAccount:${google_service_account.runner.email}"
}

output "credentials_config" {
  value = {
    type                           = "external_account"
    audience                       = "//iam.googleapis.com/${google_iam_workload_identity_pool_provider.runner.name}"
    subject_token_type             = "urn:ietf:params:oauth:token-type:jwt"
    token_url                      = "https://sts.googleapis.com/v1/token"
    service_account_impersonation_url = "https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/${google_service_account.runner.email}:generateAccessToken"
    credential_source = {
      file = "/var/run/google-identity/token"
    }
  }
}

resource "google_project_iam_member" "existing_logging" {
  project = "walnuts-dev-498009"
  role    = "roles/logging.configWriter"
  member  = "serviceAccount:${google_service_account.runner.email}"
}

resource "google_project_iam_member" "existing_viewer" {
  project = "walnuts-dev-498009"
  role    = "roles/viewer"
  member  = "serviceAccount:${google_service_account.runner.email}"
}

output "runner_configmap" {
  value = yamlencode({
    apiVersion = "v1"
    kind       = "ConfigMap"
    metadata = {
      name      = "terraform-google-cloud-wif"
      namespace = "terraform-runner"
    }
    data = {
      "credentials.json" = jsonencode({
        type                              = "external_account"
        audience                          = "//iam.googleapis.com/${google_iam_workload_identity_pool_provider.runner.name}"
        subject_token_type                = "urn:ietf:params:oauth:token-type:jwt"
        token_url                         = "https://sts.googleapis.com/v1/token"
        service_account_impersonation_url = "https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/${google_service_account.runner.email}:generateAccessToken"
        credential_source                 = { file = "/var/run/google-identity/token" }
      })
    }
  })
}
