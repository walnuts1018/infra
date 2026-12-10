variable "terraform_vault" {
  type = string
}

ephemeral "onepassword_item" "zitadel" {
  vault = var.terraform_vault
  title = "zitadel"
}
