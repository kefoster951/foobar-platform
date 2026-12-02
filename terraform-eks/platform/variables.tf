variable "cert_manager_chart_version" {
  type    = string
  default = "v1.21.3"
}

variable "acme_email" {
  description = "Optional contact email for the Let's Encrypt account. Leave empty to register without one."
  type        = string
  default     = ""
}
