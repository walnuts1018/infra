terraform {
  required_version = "~> 1.13.0"

  backend "s3" {
    bucket       = "walnuts-dev-infra-state-v2"
    key          = "google-cloud-auth/terraform.tfstate"
    region       = "ap-northeast-1"
    profile      = "infra-bootstrap"
    encrypt      = true
    use_lockfile = true
  }

  encryption {
    key_provider "pbkdf2" "state" {
      passphrase = var.state_passphrase
    }

    method "aes_gcm" "state" {
      keys = key_provider.pbkdf2.state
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

variable "state_passphrase" {
  type      = string
  sensitive = true
}
