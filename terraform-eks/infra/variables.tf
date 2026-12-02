variable "us_region" {
  type    = string
  default = "us-east-1"
}

variable "eu_region" {
  type    = string
  default = "eu-west-1"
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version. Keep it in standard support (aws eks describe-cluster-versions); extended support bills the control plane at 6x."
  type        = string
  default     = "1.37"
}

variable "api_allowed_cidrs" {
  description = "CIDRs allowed to reach the public EKS API endpoint. Set this to your own IP/32."
  type        = list(string)
  default     = ["0.0.0.0/0"] # restrict this!
}

variable "dns_zone_name" {
  description = "Public Route53 zone used for the API hostnames and ACME DNS-01 challenges"
  type        = string
  default     = "aws.kennethfoster.xyz"
}

variable "api_hostname" {
  description = "Label of the global API name. Clients use <api_hostname>.<dns_zone_name>; each region also gets <region>.<api_hostname>.<dns_zone_name>."
  type        = string
  default     = "api"
}
