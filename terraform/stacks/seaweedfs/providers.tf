terraform {
  required_providers {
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

  assume_role_with_web_identity {
    # SeaweedFSのroleArn形式(arn:aws:iam::role/<name>)はaccount-idフィールドを完全に省略しているためAWS provider側のARN検証でエラーになる
    # account-idフィールドを空文字で明示したこちらの形式はSeaweedFS側でも有効なロールARNとして解釈されるので、こちらを使う
    role_arn                = "arn:aws:iam:::role/OpenTofu"
    web_identity_token_file = var.seaweedfs_web_identity_token_file
    session_name            = "opentofu"
  }
}

variable "seaweedfs_web_identity_token_file" {
  type = string
}
