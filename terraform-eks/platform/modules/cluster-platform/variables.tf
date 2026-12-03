variable "cluster" {
  description = "This cluster's entry from the infra layer's outputs"
  type = object({
    cluster_name          = string
    region                = string
    cert_manager_role_arn = string
    cert_manager_service_account = object({
      namespace = string
      name      = string
    })
  })
}

variable "dns_zone_name" {
  description = "Public Route53 zone the ACME DNS-01 solver is scoped to"
  type        = string
}

variable "cert_manager_chart_version" {
  type = string
}

variable "acme_email" {
  type    = string
  default = ""
}

variable "acme_profile" {
  description = "Let's Encrypt certificate profile"
  type        = string
  default     = "tlsserver"
}

variable "traefik_chart_version" {
  type = string
}

variable "reloader_chart_version" {
  type = string
}

variable "kube_prometheus_stack_chart_version" {
  type = string
}

variable "blackbox_exporter_chart_version" {
  type = string
}

variable "probe_targets" {
  description = "Endpoints the blackbox exporter probes, name => URL"
  type        = map(string)
}
