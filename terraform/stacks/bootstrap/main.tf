terraform {
  required_version = "~> 1.13.0"

  backend "s3" {
    bucket       = "walnuts-dev-infra-state-v2"
    key          = "bootstrap-rebuilt-v2/terraform.tfstate"
    region       = "ap-northeast-1"
    encrypt      = true
    use_lockfile = true
  }

  encryption {
    key_provider "pbkdf2" "bootstrap" {
      passphrase = var.state_passphrase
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
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "3.9.1"
    }
    aws = {
      source  = "registry.opentofu.org/hashicorp/aws"
      version = "6.69.1"
    }
  }
}

provider "aws" {
  region = "ap-northeast-1"
}

locals {
  stacks = toset(jsondecode(file("${path.module}/../../stack-names.json")))
  state_keys = {
    for stack in local.stacks : stack => (
      stack == "seaweedfs-biscuit" ? ["minio-biscuit", "seaweedfs-biscuit"] : [stack]
    )
  }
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

variable "state_passphrase" {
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
      x509_certificate_data = format("%s\n", trimspace(var.runner_ca_certificate))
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
  for_each = local.stacks
  name     = "state"
  role     = aws_iam_role.state[each.key].name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Action    = ["s3:ListBucket"]
        Resource  = aws_s3_bucket.state.arn
        Condition = { StringLike = { "s3:prefix" = [for key in local.state_keys[each.key] : "${key}/*"] } }
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = [for key in local.state_keys[each.key] : "${aws_s3_bucket.state.arn}/${key}/terraform.tfstate"]
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = [for key in local.state_keys[each.key] : "${aws_s3_bucket.state.arn}/${key}/terraform.tfstate.tflock"]
      }
    ]
  })
}

output "state_role_arns" {
  value = { for name, role in aws_iam_role.state : name => role.arn }
}

resource "aws_rolesanywhere_profile" "state" {
  for_each         = local.stacks
  name             = "infra-state-${each.key}"
  enabled          = true
  duration_seconds = 3600
  role_arns        = [aws_iam_role.state[each.key].arn]
}

output "trust_anchor_arn" {
  value = aws_rolesanywhere_trust_anchor.runner.arn
}

output "state_profile_arns" {
  value = { for name, profile in aws_rolesanywhere_profile.state : name => profile.arn }
}

resource "aws_iam_policy" "stalwart_ses_smtp_boundary" {
  name = "infra-stalwart-ses-smtp-boundary"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "ses:SendRawEmail"
      Resource = "*"
      Condition = {
        StringLike = { "ses:FromAddress" = "*@walnuts.dev" }
      }
    }]
  })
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
        Effect   = "Allow"
        Action   = ["iam:GetUser", "iam:DeleteUser", "iam:TagUser", "iam:UntagUser", "iam:ListUserTags", "iam:ListUserPolicies", "iam:GetUserPolicy", "iam:DeleteUserPolicy", "iam:ListAccessKeys", "iam:CreateAccessKey", "iam:DeleteAccessKey", "iam:UpdateAccessKey"]
        Resource = "arn:aws:iam::*:user/stalwart-ses-smtp"
      },
      {
        Effect   = "Allow"
        Action   = ["iam:CreateUser", "iam:PutUserPolicy", "iam:PutUserPermissionsBoundary"]
        Resource = "arn:aws:iam::*:user/stalwart-ses-smtp"
        Condition = {
          StringEquals = { "iam:PermissionsBoundary" = aws_iam_policy.stalwart_ses_smtp_boundary.arn }
        }
      }
    ]
  })
}

resource "onepassword_item" "runner_identity" {
  for_each = local.stacks
  vault    = "njb3qyszkfycix7uosokugaviu"
  title    = "terraform-${each.key}-aws-identity"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "trust-anchor-arn" = { type = "STRING", value = aws_rolesanywhere_trust_anchor.runner.arn }
        "profile-arn"      = { type = "STRING", value = aws_rolesanywhere_profile.state[each.key].arn }
        "role-arn"         = { type = "STRING", value = aws_iam_role.state[each.key].arn }
      }
    }
  }
}

provider "onepassword" {}
