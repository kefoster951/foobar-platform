output "us" {
  value = {
    cluster_name = module.cluster_us.cluster_name
    endpoint     = module.cluster_us.cluster_endpoint
    region       = module.cluster_us.region

    # Names this cluster's certificate must cover
    api_fqdn          = local.api_fqdn
    regional_api_fqdn = "us.${local.api_fqdn}"

    certificate_authority_data = module.cluster_us.cluster_certificate_authority_data
    kubeconfig                 = module.cluster_us.kubeconfig_command

    cert_manager_role_arn        = module.cluster_us.cert_manager_role_arn
    cert_manager_service_account = module.cluster_us.cert_manager_service_account
  }
}

output "eu" {
  value = {
    cluster_name = module.cluster_eu.cluster_name
    endpoint     = module.cluster_eu.cluster_endpoint
    region       = module.cluster_eu.region

    # Names this cluster's certificate must cover
    api_fqdn          = local.api_fqdn
    regional_api_fqdn = "eu.${local.api_fqdn}"

    certificate_authority_data = module.cluster_eu.cluster_certificate_authority_data
    kubeconfig                 = module.cluster_eu.kubeconfig_command

    cert_manager_role_arn        = module.cluster_eu.cert_manager_role_arn
    cert_manager_service_account = module.cluster_eu.cert_manager_service_account
  }
}

output "dns_zone_name" {
  value = var.dns_zone_name
}

output "api_fqdn" {
  description = "Global API hostname, routed to the closest healthy region"
  value       = local.api_fqdn
}
