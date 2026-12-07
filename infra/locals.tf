locals {
  name_prefix = var.env

  common_tags = {
    Project     = "argotest"
    Environment = var.env
    ManagedBy   = "Terraform"
  }
}
