terraform {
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

data "aws_ssoadmin_instances" "this" {}

locals {
  sso_instance_arn = tolist(data.aws_ssoadmin_instances.this.arns)[0]
  sso_instance_id  = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]
}
