terraform {
  required_providers {
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.5.0"
    }
    talos = {
      source  = "siderolabs/talos"
      version = "0.12.0"
    }
  }
}

provider "talos" {}
provider "onepassword" {}
