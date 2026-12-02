# One provider pair per cluster: Terraform cannot iterate over providers.
#
# Credentials come from `aws eks get-token` on every call (exec plugin) rather
# than a token data source, because those tokens expire after 15 minutes and
# can fail long Helm installs. The AWS CLI uses whatever AWS_PROFILE is set.

provider "kubernetes" {
  alias = "us"

  host                   = local.infra.us.endpoint
  cluster_ca_certificate = base64decode(local.infra.us.certificate_authority_data)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", local.infra.us.cluster_name, "--region", local.infra.us.region]
  }
}

provider "helm" {
  alias = "us"

  kubernetes = {
    host                   = local.infra.us.endpoint
    cluster_ca_certificate = base64decode(local.infra.us.certificate_authority_data)

    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", local.infra.us.cluster_name, "--region", local.infra.us.region]
    }
  }
}

provider "kubernetes" {
  alias = "eu"

  host                   = local.infra.eu.endpoint
  cluster_ca_certificate = base64decode(local.infra.eu.certificate_authority_data)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", local.infra.eu.cluster_name, "--region", local.infra.eu.region]
  }
}

provider "helm" {
  alias = "eu"

  kubernetes = {
    host                   = local.infra.eu.endpoint
    cluster_ca_certificate = base64decode(local.infra.eu.certificate_authority_data)

    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", local.infra.eu.cluster_name, "--region", local.infra.eu.region]
    }
  }
}
