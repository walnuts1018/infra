terraform {
  required_providers {
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.4.0"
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

  access_key = ephemeral.onepassword_item.seaweedfs.username
  secret_key = ephemeral.onepassword_item.seaweedfs.password
}

ephemeral "onepassword_item" "seaweedfs" {
  vault = "njb3qyszkfycix7uosokugaviu"
  title = "terraform-provider-seaweedfs-s3"
}

provider "onepassword" {}
