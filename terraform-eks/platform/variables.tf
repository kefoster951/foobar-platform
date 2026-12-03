variable "state_bucket" {
  description = "S3 bucket holding the infra layer's state (the bucket in ../backend.hcl; the Makefile sets it)"
  type        = string
}

variable "state_region" {
  type    = string
  default = "us-east-1"
}

variable "cert_manager_chart_version" {
  type    = string
  default = "v1.21.3"
}

variable "acme_email" {
  description = "Optional contact email for the Let's Encrypt account. Leave empty to register without one."
  type        = string
  default     = ""
}

variable "traefik_chart_version" {
  type    = string
  default = "43.0.0"
}

variable "reloader_chart_version" {
  type    = string
  default = "2.2.21"
}

variable "kube_prometheus_stack_chart_version" {
  type    = string
  default = "94.4.1"
}

variable "blackbox_exporter_chart_version" {
  type    = string
  default = "12.0.0"
}
