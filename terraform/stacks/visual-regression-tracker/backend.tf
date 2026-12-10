terraform {
  required_version = "~> 1.13.0"

  backend "s3" {
    bucket       = "walnuts-dev-infra-state-v2"
    key          = "visual-regression-tracker/terraform.tfstate"
    region       = "ap-northeast-1"
    profile      = "infra-state"
    encrypt      = true
    use_lockfile = true
  }

  encryption {
    key_provider "aws_kms" "state" {
      kms_key_id = "alias/infra-state-runner"
      region     = "ap-northeast-1"
      profile    = "infra-state"
      key_spec   = "AES_256"
      encryption_context = {
        Stack = "visual-regression-tracker"
      }
    }

    method "aes_gcm" "state" {
      keys = key_provider.aws_kms.state
    }

    state {
      method   = method.aes_gcm.state
      enforced = true
    }

    plan {
      method   = method.aes_gcm.state
      enforced = true
    }
  }
}
