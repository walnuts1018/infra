variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}
