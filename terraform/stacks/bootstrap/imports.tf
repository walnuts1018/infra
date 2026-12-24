locals {
  existing_trust_anchor_arn = "arn:aws:rolesanywhere:ap-northeast-1:412381771768:trust-anchor/208938c6-72ac-4482-8670-6a6c0eb4854f"
  existing_state_profile_arns = {
    apps              = "arn:aws:rolesanywhere:ap-northeast-1:412381771768:profile/4b9b69af-1b77-4d54-a68e-1223162f657f"
    aws-sso           = "arn:aws:rolesanywhere:ap-northeast-1:412381771768:profile/bf93d906-0177-4975-8054-6609f75d5c43"
    cloudflare        = "arn:aws:rolesanywhere:ap-northeast-1:412381771768:profile/21acaafa-e4e1-492d-8bfa-868d38e6fe84"
    google-cloud      = "arn:aws:rolesanywhere:ap-northeast-1:412381771768:profile/510f1def-2c46-4407-9eb1-75c95d220471"
    horse             = "arn:aws:rolesanywhere:ap-northeast-1:412381771768:profile/35485195-a060-4e3f-9b14-21b1e9b03362"
    seaweedfs-biscuit = "arn:aws:rolesanywhere:ap-northeast-1:412381771768:profile/1b8d53e2-cfe5-4aa6-8bbb-58a7a967f285"
    netbird           = "arn:aws:rolesanywhere:ap-northeast-1:412381771768:profile/0bf4061a-424b-4916-8b50-a7d07105e34e"
    seaweedfs         = "arn:aws:rolesanywhere:ap-northeast-1:412381771768:profile/01a3f8b5-3646-450f-bf7f-16e380b8bb12"
    stalwart          = "arn:aws:rolesanywhere:ap-northeast-1:412381771768:profile/57c41abe-fb0b-49c7-883a-830baca7550b"
    zitadel           = "arn:aws:rolesanywhere:ap-northeast-1:412381771768:profile/3afb96fd-a402-40a9-90c6-bbb2fabbab54"
  }
  existing_runner_identity_item_ids = {
    apps              = "2vkmcyzy7cjbuyzir6effsmhb4"
    aws-sso           = "cwg5i6djlg2ymvhlevoyli7jkq"
    cloudflare        = "b7tg6kyflfqtwoefkbdiu77nki"
    google-cloud      = "kfrl6cggwgtx2fpomra4wjuioq"
    horse             = "z4z7uvoqdvivusgoew2rvz7ryq"
    seaweedfs-biscuit = "bql2w6za6yfow42h43h5s2lsa4"
    netbird           = "qnpihnmb4pc4gbwoqrdby4yeay"
    seaweedfs         = "5nzxxbfrgrd5ucdjof3pkvfoiy"
    stalwart          = "qdfyerkw3nzppyo7lujfbl44ey"
    zitadel           = "potpd3rvustkms3k3h5fvltgie"
  }
}

import {
  to = aws_s3_bucket.state
  id = "walnuts-dev-infra-state-v2"
}

import {
  to = aws_s3_bucket_public_access_block.state
  id = "walnuts-dev-infra-state-v2"
}

import {
  to = aws_s3_bucket_versioning.state
  id = "walnuts-dev-infra-state-v2"
}

import {
  to = aws_s3_bucket_server_side_encryption_configuration.state
  id = "walnuts-dev-infra-state-v2"
}

import {
  to = aws_s3_bucket_policy.state
  id = "walnuts-dev-infra-state-v2"
}

import {
  to = aws_rolesanywhere_trust_anchor.runner
  id = local.existing_trust_anchor_arn
}

import {
  for_each = local.existing_state_profile_arns
  to       = aws_iam_role.state[each.key]
  id       = "infra-state-${each.key}"
}

import {
  for_each = local.existing_state_profile_arns
  to       = aws_iam_role_policy.state[each.key]
  id       = "infra-state-${each.key}:state"
}

import {
  for_each = local.existing_state_profile_arns
  to       = aws_rolesanywhere_profile.state[each.key]
  id       = each.value
}

import {
  to = aws_iam_policy.stalwart_ses_smtp_boundary
  id = "arn:aws:iam::412381771768:policy/infra-stalwart-ses-smtp-boundary"
}

import {
  to = aws_iam_role_policy.ses_management
  id = "infra-state-stalwart:ses-management"
}

import {
  for_each = local.existing_runner_identity_item_ids
  to       = onepassword_item.runner_identity[each.key]
  id       = "vaults/njb3qyszkfycix7uosokugaviu/items/${each.value}"
}
