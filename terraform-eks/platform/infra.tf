# The infra layer's outputs are this layer's only input: cluster endpoints,
# CA data and the per-cluster cert-manager IAM roles. Nothing is hard-coded.
# When infra moves to a remote backend, only this block changes.
data "terraform_remote_state" "infra" {
  backend = "local"

  config = {
    path = "${path.module}/../infra/terraform.tfstate"
  }
}

locals {
  infra         = data.terraform_remote_state.infra.outputs
  dns_zone_name = local.infra.dns_zone_name
}
