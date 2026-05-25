variable "env" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "region" {
  type = string
}

variable "cluster_endpoint" {
  type = string
}

variable "karpenter_role_name" {
  type = string
}

variable "karpenter_queue_name" {
  type = string
}

variable "karpenter_version" {
  type = string
}

variable "alloy_version" {
  type = string
}

variable "prometheus_version" {
  type = string
}

variable "admin_role_arns" {
  type = list(string)
}

variable "readonly_role_arns" {
  type = list(string)
}

variable "readonly_only_namespaces" {
  type = list(string)
}

variable "nodepool_cpu_limit" {
  type = string
}

variable "nodepool_memory_limit" {
  type = string
}

variable "external_secrets_version" {
  type    = string
  default = "0.14.3"
}

variable "eso_role_arn" {
  type    = string
  default = ""
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "vpc_id" {
  type = string
}
