# Reloader restarts workloads when a Secret/ConfigMap they opt into changes.
# The API reads its certificate only at start-up, so when cert-manager renews
# the TLS Secret, Reloader rolls the Deployment and the init container copies
# the new key pair onto the PVC.
resource "helm_release" "reloader" {
  name             = "reloader"
  namespace        = "reloader"
  create_namespace = true

  repository = "https://stakater.github.io/stakater-charts"
  chart      = "reloader"
  version    = var.reloader_chart_version

  wait    = true
  timeout = 300

  values = [yamlencode({
    reloader = {
      # Only workloads annotated with secret.reloader.stakater.com/reload act.
      autoReloadAll          = false
      ignoreConfigMaps       = true
      readOnlyRootFileSystem = true
    }
  })]
}
