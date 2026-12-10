module "cloudflare" {
  source                                  = "../../modules/cloudflare"
  cloudflare_api_token                     = ephemeral.onepassword_item.cloudflare.credential
  amazonses_verification_token_walnuts_dev = var.amazonses_verification_token_walnuts_dev
  amazonses_dkim_tokens_walnuts_dev        = var.amazonses_dkim_tokens_walnuts_dev
}


variable "amazonses_verification_token_walnuts_dev" {
  type = string
}

variable "amazonses_dkim_tokens_walnuts_dev" {
  type = list(string)
}
