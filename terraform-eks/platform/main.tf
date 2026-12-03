locals {
  # Probed from both clusters: the global name plus each region's own.
  probe_targets = {
    api    = "https://${local.infra.api_fqdn}/health"
    us-api = "https://${local.infra.us.regional_api_fqdn}/health"
    eu-api = "https://${local.infra.eu.regional_api_fqdn}/health"
  }
}

module "us" {
  source    = "./modules/cluster-platform"
  providers = { kubernetes = kubernetes.us, helm = helm.us }

  cluster                    = local.infra.us
  dns_zone_name              = local.dns_zone_name
  cert_manager_chart_version = var.cert_manager_chart_version
  acme_email                 = var.acme_email
  traefik_chart_version      = var.traefik_chart_version
  reloader_chart_version     = var.reloader_chart_version

  kube_prometheus_stack_chart_version = var.kube_prometheus_stack_chart_version
  blackbox_exporter_chart_version     = var.blackbox_exporter_chart_version
  probe_targets                       = local.probe_targets
}

module "eu" {
  source    = "./modules/cluster-platform"
  providers = { kubernetes = kubernetes.eu, helm = helm.eu }

  cluster                    = local.infra.eu
  dns_zone_name              = local.dns_zone_name
  cert_manager_chart_version = var.cert_manager_chart_version
  acme_email                 = var.acme_email
  traefik_chart_version      = var.traefik_chart_version
  reloader_chart_version     = var.reloader_chart_version

  kube_prometheus_stack_chart_version = var.kube_prometheus_stack_chart_version
  blackbox_exporter_chart_version     = var.blackbox_exporter_chart_version
  probe_targets                       = local.probe_targets
}
