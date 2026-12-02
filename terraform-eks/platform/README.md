# platform

Per-cluster add-ons, managed by Terraform with the Kubernetes and Helm providers:

| Component | How |
|---|---|
| `gp3` default StorageClass (encrypted) | `kubernetes_storage_class_v1` |
| cert-manager | `helm_release`, chart version pinned |
| DNS-01 service account + token-request RBAC | `kubernetes_*` resources |
| ClusterIssuers: `selfsigned`, `letsencrypt-staging`, `letsencrypt-production` | local chart `charts/cluster-issuers` |
| Traefik (2 replicas, one per node) behind an AWS NLB | `helm_release`, chart version pinned |
| Reloader (opt-in restarts on Secret changes) | `helm_release`, chart version pinned |
| Route53: `us.api` / `eu.api` per region, `api` latency-routed with HTTPS health checks | `dns.tf` (root) |

This layer is separate from `../infra` because the Kubernetes/Helm providers need a
running cluster to plan against. Its only input is `infra`'s outputs (read with
`terraform_remote_state`): cluster endpoints, CA data, and each cluster's own
cert-manager IAM role. The same module (`modules/cluster-platform`) is applied to
both clusters.

## Usage

```bash
export AWS_PROFILE=<sso-profile>   # providers authenticate with `aws eks get-token`
make init plan apply
terraform output ingress_lb_hostnames   # NLB DNS name per cluster
terraform output api_endpoints          # public API URLs
```

## Design notes

- **Provider auth** uses the exec plugin (`aws eks get-token`) so tokens are fresh for
  every call; data-source tokens expire after 15 minutes and break long Helm installs.
- **ClusterIssuers** are a local Helm chart rather than `kubernetes_manifest`, which
  requires the cert-manager CRDs to exist at plan time and cannot plan a new cluster.
- **Traefik** only routes TCP by SNI with TLS passthrough (`IngressRouteTCP`): the app
  terminates TLS itself with the certificate stored on its PVC. `:80` redirects to
  `:443`; the dashboard and metrics ports are not exposed on the load balancer.
- **NLB via the in-tree AWS cloud provider** (`aws-load-balancer-type: nlb`) keeps the
  platform small. The AWS Load Balancer Controller is the production choice (IP
  targets, TLS policies, target group control) at the cost of another IRSA role.
- **`externalTrafficPolicy: Local`** preserves the client IP up to Traefik (access
  logs); the NLB health-checks each node and only sends traffic to nodes running a
  Traefik pod. With TCP passthrough the app sees Traefik's address; forwarding the
  client IP to the app would need PROXY protocol support in the app.
- **Reloader** is opt-in (`secret.reloader.stakater.com/reload` on a workload). The
  app reads its certificate only at start-up, so renewals are picked up by a restart.
- **DNS follows the load balancer, not the app**: records point at each cluster's
  Traefik NLB, which this layer owns, and `api.<zone>` needs both clusters at once
  (latency routing + per-region health checks), so it is managed here rather than
  by app deployments. Health checks hit `https://<region>.api.<zone>/health` with
  SNI, exercising DNS -> NLB -> Traefik -> app TLS end to end; a failing region is
  withdrawn from `api.<zone>`. external-dns would be the next step for self-service
  per-team hostnames.
