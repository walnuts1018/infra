terraform {
  required_providers {
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.5.0"
    }
    aws = {
      source  = "hashicorp/aws"
      version = "6.69.1"
    }
  }
}

provider "aws" {
  region                      = "us-east-1"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
  s3_use_path_style           = true

  endpoints {
    s3  = "https://seaweedfs.walnuts.dev"
    sts = "https://seaweedfs.walnuts.dev"
  }

  # Pod側のAWS_EC2_METADATA_SERVICE_ENDPOINTはOpenTofu backend "s3"(AWS本家)用のため、
  # SeaweedFS STSトークンはproviderブロック内に限定して指定する。
  assume_role_with_web_identity {
    role_arn                = "arn:aws:iam:::role/terraform-seaweedfs"
    web_identity_token_file = "/var/run/seaweedfs-identity/token"
  }
}

provider "onepassword" {}
