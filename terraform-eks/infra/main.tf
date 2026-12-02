provider "aws" {
  alias  = "us"
  region = var.us_region

  default_tags {
    tags = local.common_tags
  }
}

provider "aws" {
  alias  = "eu"
  region = var.eu_region

  default_tags {
    tags = local.common_tags
  }
}

# Route53 is a global service; the provider alias only decides which endpoint is called.
data "aws_route53_zone" "acme" {
  provider     = aws.us
  name         = var.dns_zone_name
  private_zone = false
}

# The Identity Center role name carries a random suffix per account assignment,
# so look it up rather than hard-coding it.
data "aws_iam_roles" "sso_admin" {
  provider    = aws.us
  name_regex  = "^AWSReservedSSO_AdministratorAccess_.*"
  path_prefix = "/aws-reserved/sso.amazonaws.com/"
}

locals {
  # Global API name (latency-routed across both regions) and per-region names.
  api_fqdn = "${var.api_hostname}.${var.dns_zone_name}"

  # Cluster admins are declared explicitly; root is intentionally not included.
  cluster_admin_principal_arns = {
    sso_admin = one(data.aws_iam_roles.sso_admin.arns)
  }

  common_tags = {
    project    = "foobar-api"
    managed_by = "terraform"
  }
}

module "cluster_us" {
  source    = "./modules/eks-cluster"
  providers = { aws = aws.us }

  name               = "foobar-us"
  vpc_cidr           = "10.10.0.0/16" # non-overlapping with EU, in case you peer them later
  kubernetes_version = var.kubernetes_version
  api_allowed_cidrs  = var.api_allowed_cidrs
  route53_zone_arn   = data.aws_route53_zone.acme.arn

  cluster_admin_principal_arns = local.cluster_admin_principal_arns

  tags = merge(local.common_tags, { cluster = "us" })
}

module "cluster_eu" {
  source    = "./modules/eks-cluster"
  providers = { aws = aws.eu }

  name               = "foobar-eu"
  vpc_cidr           = "10.20.0.0/16"
  kubernetes_version = var.kubernetes_version
  api_allowed_cidrs  = var.api_allowed_cidrs
  route53_zone_arn   = data.aws_route53_zone.acme.arn

  cluster_admin_principal_arns = local.cluster_admin_principal_arns

  tags = merge(local.common_tags, { cluster = "eu" })
}
