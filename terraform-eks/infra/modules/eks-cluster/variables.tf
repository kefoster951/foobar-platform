variable "name" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "az_count" {
  type    = number
  default = 2
}

variable "kubernetes_version" {
  description = "Set by the root module so both clusters always run the same version"
  type        = string
}

variable "api_allowed_cidrs" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}

variable "node_instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}

variable "node_capacity_type" {
  description = "ON_DEMAND or SPOT (SPOT is cheaper, fine for a demo)"
  type        = string
  default     = "ON_DEMAND"
}

variable "node_min_size" {
  type    = number
  default = 2
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "node_max_size" {
  type    = number
  default = 4
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "route53_zone_arn" {
  description = "ARN of the public hosted zone cert-manager may write ACME DNS-01 TXT records to"
  type        = string
}

variable "cert_manager_namespace" {
  type    = string
  default = "cert-manager"
}

variable "cert_manager_service_account" {
  description = "Service account cert-manager uses (via serviceAccountRef) to assume the DNS-01 role"
  type        = string
  default     = "cert-manager-acme-dns01-route53"
}

variable "cluster_admin_principal_arns" {
  description = "Map of name => IAM principal ARN granted AmazonEKSClusterAdminPolicy and KMS key administration"
  type        = map(string)
}
