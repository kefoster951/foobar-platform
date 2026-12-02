# The infra layer's outputs are this layer's only input: cluster endpoints,
# CA data and the per-cluster cert-manager IAM roles. Nothing is hard-coded.
data "terraform_remote_state" "infra" {
  backend = "s3"

  config = {
    bucket = var.state_bucket
    region = var.state_region
    key    = "infra/terraform.tfstate"
  }
}

locals {
  infra         = data.terraform_remote_state.infra.outputs
  dns_zone_name = local.infra.dns_zone_name
}
