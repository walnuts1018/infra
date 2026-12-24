import {
  to = zitadel_project.minio_biscuit
  id = "340410924558975368:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.minio_biscuit_console_admin
  id = "340410924558975368:minio-consoleAdmin:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.walnuts_minio_biscuit_console_admin
  id = "340418828674531565:237477703714865517:${local.zitadel_org_id}"
}
