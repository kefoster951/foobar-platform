# Traefik is the cluster's single public entry point. It sits behind an AWS
# Network Load Balancer and routes TCP connections by SNI; app TLS is passed
# through untouched so each app terminates TLS with its own certificate.
resource "helm_release" "traefik" {
  name             = "traefik"
  namespace        = "traefik"
  create_namespace = true

  repository = "https://traefik.github.io/charts"
  chart      = "traefik"
  version    = var.traefik_chart_version

  wait    = true
  timeout = 600

  values = [yamlencode({
    deployment          = { replicas = 2 }
    podDisruptionBudget = { enabled = true, maxUnavailable = 1 }

    # One replica per node, so losing a node never takes out both.
    topologySpreadConstraints = [{
      maxSkew           = 1
      topologyKey       = "kubernetes.io/hostname"
      whenUnsatisfiable = "DoNotSchedule"
      labelSelector     = { matchLabels = { "app.kubernetes.io/name" = "traefik" } }
    }]

    resources = {
      requests = { cpu = "100m", memory = "128Mi" }
      limits   = { memory = "256Mi" }
    }

    # Only IngressRoute/IngressRouteTCP CRDs are used; no Ingress objects.
    providers = {
      kubernetesCRD     = { enabled = true }
      kubernetesIngress = { enabled = false }
    }
    ingressClass = { enabled = false }

    ports = {
      # Plain HTTP only redirects to HTTPS.
      web = {
        http = {
          redirections = {
            entryPoint = { to = "websecure", scheme = "https", permanent = true }
          }
        }
      }
    }

    service = {
      annotations = {
        # In-tree AWS cloud provider: NLB (L4) instead of the default Classic ELB.
        "service.beta.kubernetes.io/aws-load-balancer-type"                              = "nlb"
        "service.beta.kubernetes.io/aws-load-balancer-cross-zone-load-balancing-enabled" = "true"
      }
      spec = {
        # Keep the client source IP at Traefik (access logs); the NLB only
        # targets nodes that run a Traefik pod. With TCP passthrough the app
        # sees Traefik's address unless PROXY protocol is used.
        externalTrafficPolicy = "Local"
      }
    }

    log       = { format = "json", level = "INFO" }
    accessLog = { enabled = true, format = "json" }

    # Prometheus metrics stay on the internal "metrics" entrypoint (:9100),
    # which is not exposed on the load balancer; a separate ClusterIP Service
    # and ServiceMonitor let Prometheus scrape it.
    metrics = {
      prometheus = {
        entryPoint     = "metrics"
        service        = { enabled = true }
        serviceMonitor = { enabled = true }
      }
    }
  })]

  # The ServiceMonitor CRD comes from kube-prometheus-stack.
  depends_on = [helm_release.kube_prometheus_stack]
}

# Read back the Service to learn the NLB's DNS name once AWS has assigned it.
data "kubernetes_service_v1" "traefik" {
  metadata {
    name      = helm_release.traefik.name
    namespace = helm_release.traefik.namespace
  }

  depends_on = [helm_release.traefik]
}
