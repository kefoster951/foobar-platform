# platform

Per-cluster add-ons (cert-manager, Traefik, monitoring) installed with Helm via Terraform.

This layer is separate from `../infra` because the Helm/Kubernetes providers need a
running cluster to plan against. It reads cluster endpoints and IAM role ARNs from
`infra`'s outputs instead of hard-coding them.
