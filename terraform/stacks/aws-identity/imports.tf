locals {
  existing_admin_permission_set_arn = "arn:aws:sso:::permissionSet/ssoins-7758e2d7d1a828a3/ps-77583722bedfb40a"
  existing_walnuts_user_id          = "37c46af8-50c1-70f0-4f51-22bcf9d4ef33"
}

import {
  to = aws_ssoadmin_permission_set.admin
  id = "${local.existing_admin_permission_set_arn},${local.sso_instance_arn}"
}

import {
  to = aws_ssoadmin_managed_policy_attachment.administrator
  id = "arn:aws:iam::aws:policy/AdministratorAccess,${local.existing_admin_permission_set_arn},${local.sso_instance_arn}"
}

import {
  to = aws_ssoadmin_managed_policy_attachment.aws_billing_read_only
  id = "arn:aws:iam::aws:policy/AWSBillingReadOnlyAccess,${local.existing_admin_permission_set_arn},${local.sso_instance_arn}"
}

import {
  to = aws_ssoadmin_managed_policy_attachment.billing
  id = "arn:aws:iam::aws:policy/job-function/Billing,${local.existing_admin_permission_set_arn},${local.sso_instance_arn}"
}

import {
  to = aws_ssoadmin_managed_policy_attachment.aws_purchase_orders_service_role
  id = "arn:aws:iam::aws:policy/AWSPurchaseOrdersServiceRolePolicy,${local.existing_admin_permission_set_arn},${local.sso_instance_arn}"
}

import {
  to = aws_identitystore_user.walnuts
  id = "${local.sso_instance_id}/${local.existing_walnuts_user_id}"
}

import {
  to = aws_ssoadmin_account_assignment.walnuts
  id = "${local.existing_walnuts_user_id},USER,${data.aws_caller_identity.current.account_id},AWS_ACCOUNT,${local.existing_admin_permission_set_arn},${local.sso_instance_arn}"
}
