terraform {
  required_providers {
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.3.1"
    }
  }
}

variable "onepassword_vault" {
  type = string
}

variable "onepassword_service_account_token" {
  type      = string
  sensitive = true
  ephemeral = true
}

provider "onepassword" {
  service_account_token = var.onepassword_service_account_token
}

resource "onepassword_item" "horse_ai" {
  vault    = var.onepassword_vault
  title    = "horse-ai"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "horse-gemini-free-api-key"    = { type = "CONCEALED", value = module.google_cloud.gemini_free_api_key }
        "horse-gemini-paid-api-key"    = { type = "CONCEALED", value = module.google_cloud.gemini_paid_api_key }
        "horse-gemini-free-project-id" = { type = "STRING", value = module.google_cloud.gemini_free_project_id }
        "horse-gemini-paid-project-id" = { type = "STRING", value = module.google_cloud.gemini_paid_project_id }
      }
    }
  }
}
