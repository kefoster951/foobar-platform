# Metrics only: Prometheus + Grafana per cluster, no Alertmanager.
#
#   Prometheus  <- kube-state-metrics, node-exporter, kubelet/cAdvisor, API server
#               <- cert-manager, Traefik      (ServiceMonitors from their charts)
#               <- blackbox exporter          (probes the public API endpoints)
#   Grafana     -> port-forward only (make grafana-us / grafana-eu)

# Owned by Terraform (not created by Helm) so that destroying this layer also
# deletes Prometheus's PVC: `helm uninstall` leaves StatefulSet PVCs behind, and
# their EBS volumes would outlive the cluster.
resource "kubernetes_namespace_v1" "monitoring" {
  metadata {
    name = "monitoring"
  }
}

resource "helm_release" "kube_prometheus_stack" {
  name      = "kube-prometheus-stack"
  namespace = kubernetes_namespace_v1.monitoring.metadata[0].name

  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  version    = var.kube_prometheus_stack_chart_version

  wait    = true
  timeout = 900

  values = [yamlencode({
    # Metrics only. Default rules stay on: the bundled dashboards query their
    # recording rules (alerting rules are visible in Prometheus but go nowhere).
    alertmanager = { enabled = false }

    # Control-plane components EKS runs for us and does not expose for scraping;
    # left on they only show up as permanently down targets.
    kubeEtcd              = { enabled = false }
    kubeScheduler         = { enabled = false }
    kubeControllerManager = { enabled = false }
    kubeProxy             = { enabled = false }

    prometheus = {
      prometheusSpec = {
        # Pick up ServiceMonitors/PodMonitors/Probes from every release and
        # namespace, not only ones labelled for this chart.
        serviceMonitorSelectorNilUsesHelmValues = false
        podMonitorSelectorNilUsesHelmValues     = false
        probeSelectorNilUsesHelmValues          = false
        ruleSelectorNilUsesHelmValues           = false

        externalLabels = { cluster = var.cluster.cluster_name }

        retention     = "7d"
        retentionSize = "8GB"
        storageSpec = {
          volumeClaimTemplate = {
            spec = {
              storageClassName = kubernetes_storage_class_v1.gp3.metadata[0].name
              accessModes      = ["ReadWriteOnce"]
              resources        = { requests = { storage = "10Gi" } }
            }
          }
        }

        resources = {
          requests = { cpu = "200m", memory = "512Mi" }
          limits   = { memory = "1536Mi" }
        }
      }
    }

    grafana = {
      # No adminPassword: the Grafana chart generates one into the
      # kube-prometheus-stack-grafana Secret (never stored in git or state).
      persistence = { enabled = false }
      resources = {
        requests = { cpu = "100m", memory = "256Mi" }
        limits   = { memory = "512Mi" }
      }

      # Grafana downloads a set of app plugins (Loki/Tempo/metrics drill-down)
      # on every start; none are used here, and the download pushed the pod
      # past its memory limit (OOMKilled).
      "grafana.ini" = {
        plugins = { preinstall_disabled = true }
      }

      # Community dashboards, downloaded from grafana.com when Grafana starts.
      dashboardProviders = {
        "dashboardproviders.yaml" = {
          apiVersion = 1
          providers = [{
            name            = "platform"
            orgId           = 1
            folder          = "Platform"
            type            = "file"
            disableDeletion = true
            editable        = false
            options         = { path = "/var/lib/grafana/dashboards/platform" }
          }]
        }
      }
      dashboards = {
        platform = {
          blackbox     = { gnetId = 13659, revision = 1, datasource = "Prometheus" }
          cert-manager = { gnetId = 20842, revision = 3, datasource = "Prometheus" }
          traefik      = { gnetId = 17347, revision = 9, datasource = "Prometheus" }
        }
      }
    }
  })]

  depends_on = [kubernetes_storage_class_v1.gp3]
}

# Probes the API from outside the app: DNS -> NLB -> Traefik (SNI) -> app TLS.
# The app has no /metrics, so this is how it is measured; it also reports the
# expiry of the certificate the app actually serves from its PVC.
resource "helm_release" "blackbox_exporter" {
  name      = "blackbox-exporter"
  namespace = helm_release.kube_prometheus_stack.namespace

  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "prometheus-blackbox-exporter"
  version    = var.blackbox_exporter_chart_version

  wait    = true
  timeout = 300

  values = [yamlencode({
    resources = {
      requests = { cpu = "10m", memory = "32Mi" }
      limits   = { memory = "64Mi" }
    }

    serviceMonitor = {
      enabled  = true
      defaults = { interval = "30s", module = "http_2xx" }
      # Every cluster probes every endpoint, so each region also sees the other.
      targets = [for name, url in var.probe_targets : { name = name, url = url }]
    }
  })]
}
