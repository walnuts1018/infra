module "b2" {
  source             = "../../modules/b2"
  application_key_id = var.b2_application_key_id
  application_key    = var.b2_application_key
}


output "b2_application_key" {
  sensitive = true
  value     = module.b2.application_key
}

variable "b2_application_key" {
  type = string
  sensitive = true
  ephemeral = true
}

variable "b2_application_key_id" {
  type = string
}
