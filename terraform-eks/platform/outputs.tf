output "ingress_lb_hostnames" {
  description = "NLB DNS name in front of Traefik, per cluster"
  value = {
    us = module.us.ingress_lb_hostname
    eu = module.eu.ingress_lb_hostname
  }
}
