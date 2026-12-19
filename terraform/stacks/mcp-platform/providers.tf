terraform {
  required_providers {
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "3.9.1"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "4.4.1"
    }
  }
}

provider "onepassword" {}

variable "onepassword_vault" {
  type    = string
  default = "minkdglb4cfiuu6e3aixrukhba"
}
