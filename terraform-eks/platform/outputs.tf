output "ingress_lb_hostnames" {
  description = "NLB DNS name in front of Traefik, per cluster"
  value = {
    us = module.us.ingress_lb_hostname
    eu = module.eu.ingress_lb_hostname
  }
}

output "api_endpoints" {
  description = "Public API URLs"
  value = {
    global = "https://${local.api_fqdn}"
    us     = "https://${local.infra.us.regional_api_fqdn}"
    eu     = "https://${local.infra.eu.regional_api_fqdn}"
  }
}
