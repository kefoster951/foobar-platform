output "cert_manager_version" {
  value = helm_release.cert_manager.version
}

output "storage_class" {
  value = kubernetes_storage_class_v1.gp3.metadata[0].name
}
