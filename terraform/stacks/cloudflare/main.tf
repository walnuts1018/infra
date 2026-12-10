module "cloudflare" {
  source                                  = "../../modules/cloudflare"
  cloudflare_api_token                     = var.cloudflare_api_token
  amazonses_verification_token_walnuts_dev = var.amazonses_verification_token_walnuts_dev
  amazonses_dkim_tokens_walnuts_dev        = var.amazonses_dkim_tokens_walnuts_dev
}

variable "cloudflare_api_token" {
  type      = string
  sensitive = true
  ephemeral = true
}

variable "amazonses_verification_token_walnuts_dev" {
  type = string
}

variable "amazonses_dkim_tokens_walnuts_dev" {
  type = list(string)
}
