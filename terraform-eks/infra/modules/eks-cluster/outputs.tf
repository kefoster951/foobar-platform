output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "cluster_certificate_authority_data" {
  description = "Base64-encoded cluster CA certificate, used by the platform layer's Kubernetes/Helm providers"
  value       = module.eks.cluster_certificate_authority_data
}

output "region" {
  value = data.aws_region.current.name
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "kubeconfig_command" {
  value = "aws eks update-kubeconfig --region ${data.aws_region.current.name} --name ${module.eks.cluster_name} --alias ${module.eks.cluster_name}"
}

output "cert_manager_role_arn" {
  value = module.cert_manager_irsa.iam_role_arn
}

output "cert_manager_service_account" {
  description = "namespace/name of the service account trusted by the cert-manager DNS-01 role"
  value = {
    namespace = var.cert_manager_namespace
    name      = var.cert_manager_service_account
  }
}
