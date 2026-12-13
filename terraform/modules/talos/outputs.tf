output "talosconfig" {
  value     = data.talos_client_configuration.this.talos_config
  sensitive = true
}

output "boot_iso_urls" {
  value = {
    for name, node in var.nodes : name => "https://factory.talos.dev/image/${talos_image_factory_schematic.node[name].id}/${var.talos_version}/metal-amd64${node.secure_boot ? "-secureboot" : ""}.iso"
  }
}
