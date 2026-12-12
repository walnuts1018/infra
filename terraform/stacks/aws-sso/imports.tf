locals {
  aws_project_id = "354022115113959482"
}

import {
  to = zitadel_project.aws
  id = "${local.aws_project_id}:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.aws_user
  id = "${local.aws_project_id}:aws_user:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.walnuts_aws_user
  id = "383462134488498233:${local.zitadel_human_user_ids.walnuts}:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_saml.aws_iam_identity_center
  id = "354022169019155440:${local.aws_project_id}:${local.zitadel_org_id}"
}
