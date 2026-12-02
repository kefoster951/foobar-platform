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
| `terraform-eks/bootstrap/` | S3 bucket for Terraform state (versioned, encrypted, TLS-only); generates `backend.hcl` |
| `terraform-eks/infra/` | VPCs, EKS clusters, IAM (EBS CSI, cert-manager DNS-01), cluster access |
| `terraform-eks/platform/` | Per-cluster add-ons (cert-manager, Traefik, monitoring) via Helm. In progress |

## Prerequisites

- An AWS IAM Identity Center profile with admin access to the target account
  (`export AWS_PROFILE=<profile>`)
- Terraform >= 1.6, kubectl, helm, AWS CLI v2

## Usage

State lives in S3 with native lockfiles. Create the bucket once:

```bash
cd terraform-eks/bootstrap
terraform init && terraform apply     # writes ../backend.hcl
```

Then each layer, in order:

```bash
cd terraform-eks/infra
make init plan apply
make kubeconfig    # adds foobar-us / foobar-eu contexts

cd ../platform
make init plan apply
```
