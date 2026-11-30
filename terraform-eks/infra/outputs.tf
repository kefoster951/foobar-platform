output "us" {
  value = {
    cluster_name = module.cluster_us.cluster_name
    endpoint     = module.cluster_us.cluster_endpoint
    kubeconfig   = module.cluster_us.kubeconfig_command

    cert_manager_role_arn = module.cluster_us.cert_manager_role_arn
  }
}

output "eu" {
  value = {
    cluster_name = module.cluster_eu.cluster_name
    endpoint     = module.cluster_eu.cluster_endpoint
    kubeconfig   = module.cluster_eu.kubeconfig_command

    cert_manager_role_arn = module.cluster_eu.cert_manager_role_arn
  }
}
