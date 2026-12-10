terraform {
  required_version = "~> 1.13.0"

  backend "s3" {
    bucket       = "walnuts-dev-infra-state-v2"
    key          = "bootstrap/terraform.tfstate"
    region       = "ap-northeast-1"
    profile      = "infra-bootstrap"
    encrypt      = true
    use_lockfile = true
  }

  encryption {
    key_provider "pbkdf2" "bootstrap" {
      passphrase = var.bootstrap_state_passphrase
    }
    method "aes_gcm" "bootstrap" {
      keys = key_provider.pbkdf2.bootstrap
    }
    state {
      method   = method.aes_gcm.bootstrap
      enforced = true
    }
    plan {
      method   = method.aes_gcm.bootstrap
      enforced = true
    }
  }
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.69.1"
    }
  }
}

provider "aws" {
  region  = "ap-northeast-1"
  profile = "infra-bootstrap"
}

locals {
  stacks = toset(jsondecode(file("${path.module}/../../stack-names.json")))
}

resource "aws_s3_bucket" "state" {
  bucket = "walnuts-dev-infra-state-v2"
  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = aws_s3_bucket.state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_policy" "state" {
  bucket = aws_s3_bucket.state.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource  = [aws_s3_bucket.state.arn, "${aws_s3_bucket.state.arn}/*"]
      Condition = { Bool = { "aws:SecureTransport" = "false" } }
    }]
  })
}

resource "aws_kms_key" "state" {
  for_each                = toset(["runner", "google-cloud-auth"])
  description             = "OpenTofu state and plan: ${each.key}"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_kms_alias" "state" {
  for_each      = aws_kms_key.state
  name          = "alias/infra-state-${each.key}"
  target_key_id = each.value.key_id
}

variable "bootstrap_state_passphrase" {
  type      = string
  sensitive = true
}

variable "runner_ca_certificate" {
  type        = string
  description = "PEM-encoded public CA certificate for the runner workload certificates"
}

resource "aws_rolesanywhere_trust_anchor" "runner" {
  name    = "infra-terraform"
  enabled = true

  source {
    source_type = "CERTIFICATE_BUNDLE"

    source_data {
      x509_certificate_data = var.runner_ca_certificate
    }
  }
}

resource "aws_iam_role" "state" {
  for_each = local.stacks
  name     = "infra-state-${each.key}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "rolesanywhere.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:SetSourceIdentity", "sts:TagSession"]
      Condition = {
        ArnEquals = {
          "aws:SourceArn" = aws_rolesanywhere_trust_anchor.runner.arn
        }
        StringEquals = {
          "aws:PrincipalTag/x509Subject/CN" = "terraform-${each.key}"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "state" {
  for_each = aws_iam_role.state
  name     = "state"
  role     = each.value.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = aws_s3_bucket.state.arn
        Condition = { StringLike = { "s3:prefix" = ["${each.key}/*", "env:/"] } }
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = "${aws_s3_bucket.state.arn}/${each.key}/terraform.tfstate"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "${aws_s3_bucket.state.arn}/${each.key}/terraform.tfstate.tflock"
      },
      {
        Effect   = "Allow"
        Action   = ["kms:Encrypt", "kms:Decrypt", "kms:GenerateDataKey"]
        Resource = aws_kms_key.state["runner"].arn
        Condition = {
          StringEquals = { "kms:EncryptionContext:Stack" = each.key }
        }
      },
      {
        Effect   = "Allow"
        Action   = ["kms:DescribeKey"]
        Resource = aws_kms_key.state["runner"].arn
      }
    ]
  })
}

output "state_role_arns" {
  value = { for name, role in aws_iam_role.state : name => role.arn }
}

resource "aws_rolesanywhere_profile" "state" {
  for_each         = aws_iam_role.state
  name             = "infra-state-${each.key}"
  enabled          = true
  duration_seconds = 3600
  role_arns        = [each.value.arn]
}

output "trust_anchor_arn" {
  value = aws_rolesanywhere_trust_anchor.runner.arn
}

output "state_profile_arns" {
  value = { for name, profile in aws_rolesanywhere_profile.state : name => profile.arn }
}

resource "aws_iam_role_policy" "ses_management" {
  name = "ses-management"
  role = aws_iam_role.state["stalwart"].name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ses:GetIdentity*", "ses:VerifyDomainIdentity", "ses:VerifyDomainDkim", "ses:SetIdentityMailFromDomain", "ses:DeleteIdentity", "ses:ListIdentities"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = ["iam:GetUser", "iam:CreateUser", "iam:DeleteUser", "iam:TagUser", "iam:UntagUser", "iam:ListUserTags", "iam:ListUserPolicies", "iam:GetUserPolicy", "iam:PutUserPolicy", "iam:DeleteUserPolicy", "iam:ListAccessKeys", "iam:CreateAccessKey", "iam:DeleteAccessKey", "iam:UpdateAccessKey"]
        Resource = "arn:aws:iam::*:user/stalwart-ses-smtp"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "identity_center" {
  role       = aws_iam_role.state["aws-identity"].name
  policy_arn = "arn:aws:iam::aws:policy/AWSSSOMasterAccountAdministrator"
}

resource "aws_iam_role_policy_attachment" "identity_store" {
  role       = aws_iam_role.state["aws-identity"].name
  policy_arn = "arn:aws:iam::aws:policy/AWSIdentityStoreFullAccess"
}

output "runner_aws_configmaps" {
  value = yamlencode({
    apiVersion = "v1"
    kind       = "List"
    items = [
      for stack, role in aws_iam_role.state : {
        apiVersion = "v1"
        kind       = "ConfigMap"
        metadata   = { name = "terraform-${stack}-aws-config", namespace = "terraform-runner" }
        data = {
          config = join("\n", [
            "[profile infra-state]",
            "region = ap-northeast-1",
            "credential_process = /usr/local/bin/aws_signing_helper credential-process --certificate /var/run/aws-identity/tls.crt --private-key /var/run/aws-identity/tls.key --trust-anchor-arn ${aws_rolesanywhere_trust_anchor.runner.arn} --profile-arn ${aws_rolesanywhere_profile.state[stack].arn} --role-arn ${role.arn}",
            "[profile infra-aws]",
            "region = ap-northeast-1",
            "credential_process = /usr/local/bin/aws_signing_helper credential-process --certificate /var/run/aws-identity/tls.crt --private-key /var/run/aws-identity/tls.key --trust-anchor-arn ${aws_rolesanywhere_trust_anchor.runner.arn} --profile-arn ${aws_rolesanywhere_profile.state[stack].arn} --role-arn ${role.arn}",
            ""
          ])
        }
      }
    ]
  })
}
