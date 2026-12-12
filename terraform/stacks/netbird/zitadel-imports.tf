import {
  to = zitadel_project.netbird
  id = "383340453702926638:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.netbird_user
  id = "383340453702926638:user:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.netbird
  id = "383350301979050286:383340453702926638:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.walnuts_netbird_user
  id = "383349884360589409:237477703714865517:${local.zitadel_org_id}"
}
