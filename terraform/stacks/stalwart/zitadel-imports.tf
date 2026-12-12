import {
  to = zitadel_project.stalwart
  id = "360384713841443019:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.stalwart_user
  id = "360384713841443019:user:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.stalwart
  id = "383372476945530937:360384713841443019:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.walnuts_stalwart_user
  id = "383381396636303417:237477703714865517:${local.zitadel_org_id}"
}
