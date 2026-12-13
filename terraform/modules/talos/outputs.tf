output "talosconfig" {
  value     = data.talos_client_configuration.this.talos_config
  sensitive = true
}

output "machine_configurations" {
  value     = { for name, config in data.talos_machine_configuration.node : name => config.machine_configuration }
  sensitive = true
}

output "boot_iso_urls" {
  value = {
    for name, image in data.talos_image_factory_urls.node :
    name => local.inventory[name].secure_boot ? image.urls.iso_secureboot : image.urls.iso
  }
}
