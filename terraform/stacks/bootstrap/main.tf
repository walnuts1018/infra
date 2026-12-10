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
  stacks = toset(["aws-identity", "aws-ses", "cloudflare", "google-cloud", "b2", "zitadel", "netbird", "seaweedfs", "secrets"])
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
  for_each                = local.stacks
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

variable "oidc_issuer" {
  type = string
  validation {
    condition     = can(regex("^https://[A-Za-z0-9.-]+(/.*)?$", var.oidc_issuer)) && !can(regex("^https://[0-9.]+(/|$)", var.oidc_issuer))
    error_message = "AWS federation requires a publicly reachable HTTPS issuer with discovery and JWKS endpoints."
  }
}

variable "oidc_thumbprints" {
  type    = list(string)
  default = []
}

resource "aws_iam_openid_connect_provider" "runner" {
  url             = var.oidc_issuer
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = var.oidc_thumbprints
}

resource "aws_iam_role" "state" {
  for_each = local.stacks
  name     = "infra-state-${each.key}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.runner.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "${trimprefix(var.oidc_issuer, "https://")}:aud" = "sts.amazonaws.com"
          "${trimprefix(var.oidc_issuer, "https://")}:sub" = "system:serviceaccount:terraform:terraform-${each.key}"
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
        Action   = ["kms:Encrypt", "kms:Decrypt", "kms:GenerateDataKey", "kms:DescribeKey"]
        Resource = aws_kms_key.state[each.key].arn
      }
    ]
  })
}

output "state_role_arns" {
  value = { for name, role in aws_iam_role.state : name => role.arn }
}
