variable "terraform_vault" {
  type = string
}

ephemeral "onepassword_item" "b2" {
  vault = var.terraform_vault
  title = "b2"
}
