module "us" {
  source    = "./modules/cluster-platform"
  providers = { kubernetes = kubernetes.us, helm = helm.us }

  cluster                    = local.infra.us
  dns_zone_name              = local.dns_zone_name
  cert_manager_chart_version = var.cert_manager_chart_version
  acme_email                 = var.acme_email
  traefik_chart_version      = var.traefik_chart_version
  reloader_chart_version     = var.reloader_chart_version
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
}
