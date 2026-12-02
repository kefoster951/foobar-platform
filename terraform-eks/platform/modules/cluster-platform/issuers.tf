# ClusterIssuers are cert-manager custom resources. They are installed as a
# small local chart instead of kubernetes_manifest, which needs the CRDs to
# exist at plan time and so cannot plan a fresh cluster.
#
# Helm does not notice template-only changes to a local chart: bump the
# chart's version in Chart.yaml whenever a template changes.
resource "helm_release" "cluster_issuers" {
  name      = "cluster-issuers"
  namespace = local.cert_manager_namespace
  chart     = "${path.module}/../../charts/cluster-issuers"

  values = [yamlencode({
    acme = {
      email   = var.acme_email
      profile = var.acme_profile
    }

    dns01 = {
      region             = var.cluster.region
      role               = var.cluster.cert_manager_role_arn
      serviceAccountName = local.dns01_service_account
      dnsZones           = [var.dns_zone_name]
    }
  })]

  depends_on = [
    helm_release.cert_manager,
    kubernetes_role_binding_v1.dns01_token,
    kubernetes_service_account_v1.dns01,
  ]
}
