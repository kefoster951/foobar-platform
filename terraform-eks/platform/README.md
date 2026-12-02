# platform

Per-cluster add-ons, managed by Terraform with the Kubernetes and Helm providers:

| Component | How |
|---|---|
| `gp3` default StorageClass (encrypted) | `kubernetes_storage_class_v1` |
| cert-manager | `helm_release`, chart version pinned |
| DNS-01 service account + token-request RBAC | `kubernetes_*` resources |
| ClusterIssuers: `selfsigned`, `letsencrypt-staging`, `letsencrypt-production` | local chart `charts/cluster-issuers` |

This layer is separate from `../infra` because the Kubernetes/Helm providers need a
running cluster to plan against. Its only input is `infra`'s outputs (read with
`terraform_remote_state`): cluster endpoints, CA data, and each cluster's own
cert-manager IAM role. The same module (`modules/cluster-platform`) is applied to
both clusters.

## Usage

```bash
export AWS_PROFILE=<sso-profile>   # providers authenticate with `aws eks get-token`
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

## Design notes

- **Provider auth** uses the exec plugin (`aws eks get-token`) so tokens are fresh for
  every call; data-source tokens expire after 15 minutes and break long Helm installs.
- **ClusterIssuers** are a local Helm chart rather than `kubernetes_manifest`, which
  requires the cert-manager CRDs to exist at plan time and cannot plan a new cluster.
