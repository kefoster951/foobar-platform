# foobar-platform

Platform repository for deploying [foobar-api](https://github.com/kefoster951/foobar-api)
over HTTPS on two Kubernetes clusters (AWS EKS, `us-east-1` and `eu-west-1`), with TLS
certificates served from a PersistentVolumeClaim.

The application code and container image live in the app repository. This repository
owns everything needed to run it: infrastructure, cluster add-ons and deployment config.
The image tag is the contract between the two.

## API endpoints

| Hostname | Routes to |
|---|---|
| `api.aws.kennethfoster.xyz` | Closest healthy region (Route53 latency routing with health checks) |
| `us.api.aws.kennethfoster.xyz` | US cluster only |
| `eu.api.aws.kennethfoster.xyz` | EU cluster only |

```
client -> Route53 (api: latency + health checks) -> NLB (per region)
       -> Traefik (TLS passthrough, routes by SNI) -> foobar-api (TLS, cert on PVC)
```

## Layout

| Path | Purpose |
|---|---|
| `terraform-eks/bootstrap/` | S3 bucket for Terraform state (versioned, encrypted, TLS-only); generates `backend.hcl` |
| `terraform-eks/infra/` | VPCs, EKS clusters, IAM (EBS CSI, cert-manager DNS-01), cluster access, API hostnames |
| `terraform-eks/platform/` | Per-cluster add-ons: cert-manager + Let's Encrypt issuers, Traefik + NLB, Reloader, Prometheus/Grafana, blackbox probes; Route53 records and health checks. See [its README](terraform-eks/platform/README.md) |
| `deploy/` | foobar-api manifests: Kustomize base + `us` / `eu` overlays |

## Prerequisites

- An AWS account and an IAM Identity Center (SSO) profile with admin access
- A **public Route53 hosted zone** for the API domain, already delegated
  (default `aws.kennethfoster.xyz`; see [Configuration](#configuration))
- Terraform >= 1.10, AWS CLI v2, kubectl, make, jq
  (helm is optional, Terraform installs the charts)

## Configuration

| Setting | Where |
|---|---|
| DNS zone and API label (`dns_zone_name`, `api_hostname`) | `terraform-eks/infra/variables.tf`; the platform layer reads them from infra's outputs |
| Hostnames in the certificate and SNI routes | `deploy/overlays/{us,eu}/kustomization.yaml`; update them if the zone changes |
| Who can reach the EKS API endpoints (`api_allowed_cidrs`) | `terraform-eks/infra/variables.tf`; defaults to open, set it to your IP range |
| Regions, Kubernetes version (`1.37`) | `terraform-eks/infra/variables.tf` |
| App image tag | `deploy/base/kustomization.yaml` (`images[].newTag`) |
| Chart versions | `terraform-eks/platform/variables.tf` |

## Deploy

All commands run from the repository root unless noted, with the AWS profile exported:

```bash
export AWS_PROFILE=<sso-profile>
aws sso login
```

### 1. Terraform state bucket (once per account)

```bash
cd terraform-eks/bootstrap
make init plan apply          # creates the bucket, writes ../backend.hcl
cd -
```

### 2. Infrastructure: VPCs and EKS clusters (~15 min)

```bash
cd terraform-eks/infra
make init plan apply
make kubeconfig               # adds kube contexts foobar-us and foobar-eu
kubectl --context foobar-us get nodes
kubectl --context foobar-eu get nodes
cd -
```

### 3. Platform: add-ons and DNS (~10 min)

```bash
cd terraform-eks/platform
make init plan apply
terraform output api_endpoints
cd -
```

This installs the add-ons on both clusters and creates `us.api`, `eu.api` and the
latency-routed `api` records pointing at each cluster's NLB.

### 4. Application

```bash
cd deploy
make diff-us                  # review, then:
make apply-us
make diff-eu
make apply-eu
cd -
```

On a new cluster cert-manager requests the certificate from Let's Encrypt with a DNS-01
challenge. The pod stays in `Init` until the `foobar-tls` Secret exists, usually 1-2
minutes:

```bash
kubectl --context foobar-us -n foobar get certificate,pvc,pods
```

Optional: Let's Encrypt limits duplicate certificates (5 per week for the same names).
When rebuilding often, back up the Secret before teardown and restore it before step 4.
cert-manager reuses a valid certificate instead of requesting a new one:

```bash
kubectl --context foobar-us -n foobar get secret foobar-tls -o yaml > foobar-tls-us.yaml  # before teardown
kubectl --context foobar-us apply -f deploy/base/namespace.yaml                            # after rebuild
kubectl --context foobar-us apply -f foobar-tls-us.yaml
```

Keep these files out of git (`backups/` is ignored); they contain the private key.

### 5. Verify

```bash
for h in api us.api eu.api; do
  curl -s -o /dev/null -w "$h %{http_code}\n" https://$h.aws.kennethfoster.xyz/health
done
curl -s https://api.aws.kennethfoster.xyz/api   # "name" shows which region answered (us / eu)
```

The Route53 health checks need a minute or two before `api` routes to both regions.

### 6. Monitoring

```bash
cd terraform-eks/platform
make grafana-us               # prints the admin password, port-forwards to http://localhost:3000
```

The **Platform** folder has the Blackbox (endpoint probes and served certificate
expiry), cert-manager and Traefik dashboards. See
[Monitoring](terraform-eks/platform/README.md#monitoring).

## Releasing a new app version

The app repository's CI publishes `ghcr.io/kefoster951/foobar-api:<semver>` on a `vX.Y.Z`
tag. Bump `newTag` in `deploy/base/kustomization.yaml`, then `make diff-us apply-us`
and `make diff-eu apply-eu` in `deploy/`. The deployment uses `Recreate`, because the
certificate PVC is ReadWriteOnce, so each region is briefly down during a release.
`api` fails over to the other region via its health check.

## Teardown

Reverse order. The app goes first so its PVC releases the EBS volume, and the platform
goes before infra so the NLBs (created by Kubernetes, not Terraform) are deleted while
the clusters still exist:

```bash
cd deploy && make delete-us delete-eu && cd -
cd terraform-eks/platform && make destroy && cd -
cd terraform-eks/infra && make destroy && cd -
```

The state bucket (`bootstrap`) is kept; it has `prevent_destroy` against accidental
deletion.
