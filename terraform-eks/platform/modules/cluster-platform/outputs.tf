output "cert_manager_version" {
  value = helm_release.cert_manager.version
}

output "storage_class" {
  value = kubernetes_storage_class_v1.gp3.metadata[0].name
}

output "ingress_lb_hostname" {
  description = "DNS name of the NLB in front of Traefik (alias target for this cluster's API records)"
  value       = try(data.kubernetes_service_v1.traefik.status[0].load_balancer[0].ingress[0].hostname, null)
}
