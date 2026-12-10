module "b2" {
  source             = "../../modules/b2"
  application_key_id = ephemeral.onepassword_item.b2.username
  application_key    = ephemeral.onepassword_item.b2.password
}


output "b2_application_key" {
  sensitive = true
  value     = module.b2.application_key
}


