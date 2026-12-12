import {
  to = google_project.gemini_free
  id = local.free_project_id
}

import {
  to = google_project.gemini_paid
  id = local.paid_project_id
}

import {
  to = google_apikeys_key.gemini_free
  id = "projects/471988777845/locations/global/keys/horse-gemini-free"
}

import {
  to = google_apikeys_key.gemini_paid
  id = "projects/912318903625/locations/global/keys/8ac6d20e-0750-4b76-9541-367d3e8e2efa"
}

import {
  to = restapi_object.gemini_paid_spend_cap
  id = "/v1/billingAccounts/019D78-92E856-0D00FC/budgets/84051a41-3470-4cc5-9ee6-89e00401f306"
}
