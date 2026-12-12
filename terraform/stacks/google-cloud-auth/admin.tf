resource "google_project_iam_member" "owner" {
  for_each = toset([local.free_project_id, local.paid_project_id, "walnuts-dev-498009"])

  project = each.value
  role    = "roles/owner"
  member  = "user:ryota.juglans@gmail.com"
}

resource "google_billing_account_iam_member" "billing_admin" {
  billing_account_id = var.billing_account_id
  role               = "roles/billing.admin"
  member             = "user:ryota.juglans@gmail.com"
}

import {
  for_each = toset([local.free_project_id, local.paid_project_id, "walnuts-dev-498009"])

  to = google_project_iam_member.owner[each.key]
  id = "${each.value} roles/owner user:ryota.juglans@gmail.com"
}

import {
  to = google_billing_account_iam_member.billing_admin
  id = "${nonsensitive(var.billing_account_id)} roles/billing.admin user:ryota.juglans@gmail.com"
}
