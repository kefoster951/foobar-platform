locals {
  cert_manager_namespace = var.cluster.cert_manager_service_account.namespace
  dns01_service_account  = var.cluster.cert_manager_service_account.name
}

resource "helm_release" "cert_manager" {
  name             = "cert-manager"
  namespace        = local.cert_manager_namespace
  create_namespace = true

  repository = "https://charts.jetstack.io"
  chart      = "cert-manager"
  version    = var.cert_manager_chart_version

  wait    = true
  timeout = 600

  values = [yamlencode({
    crds = {
      enabled = true
      # Keep CRDs (and therefore every Certificate) if the release is removed.
      keep = true
    }

    replicaCount        = 2
    podDisruptionBudget = { enabled = true, minAvailable = 1 }

    webhook = {
      replicaCount        = 2
      podDisruptionBudget = { enabled = true, minAvailable = 1 }
    }

    cainjector = {
      replicaCount        = 2
      podDisruptionBudget = { enabled = true, minAvailable = 1 }
    }

    # Check DNS-01 propagation against public resolvers only, so the result
    # matches what Let's Encrypt sees rather than VPC DNS.
    extraArgs = [
      "--dns01-recursive-nameservers-only",
      "--dns01-recursive-nameservers=8.8.8.8:53,1.1.1.1:53",
    ]

    prometheus = {
      enabled        = true
      servicemonitor = { enabled = true }
    }
  })]

  # The ServiceMonitor CRD comes from kube-prometheus-stack.
  depends_on = [helm_release.kube_prometheus_stack]
}

# Identity the Route53 DNS-01 solver runs as. cert-manager requests a token
# for this service account and exchanges it for the cluster's IAM role, whose
# trust policy (infra layer) names exactly this namespace/name.
resource "kubernetes_service_account_v1" "dns01" {
  # No pod ever runs as this account; cert-manager only requests tokens for it.
  automount_service_account_token = false

  metadata {
    name      = local.dns01_service_account
    namespace = local.cert_manager_namespace
  }

  depends_on = [helm_release.cert_manager]
}

# Allow the cert-manager controller to request tokens for that service
# account, and nothing else.
resource "kubernetes_role_v1" "dns01_token" {
  metadata {
    name      = "${local.dns01_service_account}-tokenrequest"
    namespace = local.cert_manager_namespace
  }

  rule {
    api_groups     = [""]
    resources      = ["serviceaccounts/token"]
    resource_names = [local.dns01_service_account]
    verbs          = ["create"]
  }

  depends_on = [helm_release.cert_manager]
}

resource "kubernetes_role_binding_v1" "dns01_token" {
  metadata {
    name      = "${local.dns01_service_account}-tokenrequest"
    namespace = local.cert_manager_namespace
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role_v1.dns01_token.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = helm_release.cert_manager.name
    namespace = local.cert_manager_namespace
  }
}
