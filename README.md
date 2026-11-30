# foobar-platform

Platform repository for deploying [foobar-api](https://github.com/kefoster951/foobar-api)
over HTTPS on two Kubernetes clusters (AWS EKS, `us-east-1` and `eu-west-1`), with TLS
certificates served from a PersistentVolumeClaim.

Status: infrastructure is in place; the platform add-ons and application deployment are
being built next.

The application code and container image live in the app repository. This repository
owns everything needed to run it: infrastructure, cluster add-ons and deployment config.
The image tag is the contract between the two.

## Layout

| Path | Purpose |
|---|---|
| `terraform-eks/infra/` | VPCs, EKS clusters, IAM (EBS CSI, cert-manager DNS-01), cluster access |
| `terraform-eks/platform/` | Per-cluster add-ons (cert-manager, Traefik, monitoring) via Helm. In progress |

## Prerequisites

- An AWS IAM Identity Center profile with admin access to the target account
  (`export AWS_PROFILE=<profile>`)
- Terraform >= 1.6, kubectl, helm, AWS CLI v2

## Infrastructure

```bash
cd terraform-eks/infra
terraform init
terraform plan -out=tfplan
terraform apply tfplan
make kubeconfig   # adds foobar-us / foobar-eu contexts
```
