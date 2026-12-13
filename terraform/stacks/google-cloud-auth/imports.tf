locals {
  existing_wif_pool_id     = "projects/471988777845/locations/global/workloadIdentityPools/opentofu"
  existing_wif_provider_id = "${local.existing_wif_pool_id}/providers/kurumi"
  existing_runner_service_account_emails = {
    google-cloud = "opentofu-google-cloud@walnuts-horse-gemini-free.iam.gserviceaccount.com"
    horse        = "opentofu-horse@walnuts-horse-gemini-free.iam.gserviceaccount.com"
  }
  existing_runner_wif_item_ids = {
    google-cloud = "pk37slgjogqxhe4cdqaobz55jy"
    horse        = "cpjrxyytjtxyoudmw2ng557af4"
  }
}

import {
  to = google_iam_workload_identity_pool.runner
  id = local.existing_wif_pool_id
}

import {
  to = google_iam_workload_identity_pool_provider.runner
  id = local.existing_wif_provider_id
}

import {
  for_each = local.subjects
  to       = google_service_account.runner[each.key]
  id       = "projects/${local.free_project_id}/serviceAccounts/${local.existing_runner_service_account_emails[each.key]}"
}

import {
  for_each = local.subjects
  to       = google_service_account_iam_member.runner[each.key]
  id       = "projects/${local.free_project_id}/serviceAccounts/${local.existing_runner_service_account_emails[each.key]} roles/iam.workloadIdentityUser principal://iam.googleapis.com/${local.existing_wif_pool_id}/subject/${each.value}"
}

import {
  for_each = local.project_roles
  to       = google_project_iam_member.runner[each.key]
  id       = "${each.value.project} ${each.value.role} serviceAccount:${local.existing_runner_service_account_emails["horse"]}"
}

import {
  to = google_project_iam_member.billing_project_manager
  id = "${local.paid_project_id} roles/billing.projectManager serviceAccount:${local.existing_runner_service_account_emails["horse"]}"
}

import {
  to = google_billing_account_iam_member.billing_user
  id = "${nonsensitive(var.billing_account_id)} roles/billing.user serviceAccount:${local.existing_runner_service_account_emails["horse"]}"
}

import {
  to = google_project_iam_custom_role.budget_manager
  id = "projects/${local.paid_project_id}/roles/opentofuBudgetManager"
}

import {
  to = google_project_iam_member.budget_manager
  id = "${local.paid_project_id} projects/${local.paid_project_id}/roles/opentofuBudgetManager serviceAccount:${local.existing_runner_service_account_emails["horse"]}"
}

import {
  to = google_project_iam_member.existing_logging
  id = "walnuts-dev-498009 roles/logging.configWriter serviceAccount:${local.existing_runner_service_account_emails["google-cloud"]}"
}

import {
  to = google_project_iam_member.existing_viewer
  id = "walnuts-dev-498009 roles/viewer serviceAccount:${local.existing_runner_service_account_emails["google-cloud"]}"
}

import {
  to = google_project_iam_member.existing_service_usage
  id = "walnuts-dev-498009 roles/serviceusage.serviceUsageAdmin serviceAccount:${local.existing_runner_service_account_emails["google-cloud"]}"
}

import {
  for_each = local.existing_runner_wif_item_ids
  to       = onepassword_item.runner_credentials[each.key]
  id       = "vaults/njb3qyszkfycix7uosokugaviu/items/${each.value}"
}
