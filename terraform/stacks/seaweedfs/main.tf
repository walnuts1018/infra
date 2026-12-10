module "seaweedfs" {
  source = "../../modules/seaweedfs"
  web_identity_token_file = var.seaweedfs_web_identity_token_file
}

variable "seaweedfs_web_identity_token_file" {
  type = string
}
