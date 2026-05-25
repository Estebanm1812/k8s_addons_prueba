locals {
  full_name   = var.cluster_name
  common_tags = merge(var.tags, { ManagedBy = "terraform", Environment = var.env })
}
