data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_region" "current" {}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)
}

################################################################################
# Network
################################################################################
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.21"

  name = var.name
  cidr = var.vpc_cidr
  azs  = local.azs

  private_subnets = [for i, _ in local.azs : cidrsubnet(var.vpc_cidr, 4, i)]
  public_subnets  = [for i, _ in local.azs : cidrsubnet(var.vpc_cidr, 8, i + 48)]

  # One NAT gateway keeps cost down. For production use one per AZ.
  enable_nat_gateway   = true
  single_nat_gateway   = true
  enable_dns_hostnames = true

  # Lets AWS load balancers / Traefik's Service type=LoadBalancer pick subnets
  public_subnet_tags  = { "kubernetes.io/role/elb" = 1 }
  private_subnet_tags = { "kubernetes.io/role/internal-elb" = 1 }

  tags = var.tags
}

################################################################################
# EBS CSI driver IAM role (IRSA), required for PVCs to work on EKS
################################################################################
module "ebs_csi_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.52"

  role_name             = "${var.name}-ebs-csi"
  attach_ebs_csi_policy = true

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:ebs-csi-controller-sa"]
    }
  }

  tags = var.tags
}

################################################################################
# Cluster
################################################################################
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.37"

  cluster_name    = var.name
  cluster_version = var.kubernetes_version

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  cluster_endpoint_public_access       = true
  cluster_endpoint_public_access_cidrs = var.api_allowed_cidrs

  # Cluster access is declared explicitly instead of "whoever ran terraform".
  # With the creator flag on, switching the operator identity (root -> SSO)
  # would silently replace the admin entry and the KMS key administrators.
  enable_cluster_creator_admin_permissions = false

  access_entries = {
    for key, arn in var.cluster_admin_principal_arns : key => {
      principal_arn = arn
      type          = "STANDARD"

      policy_associations = {
        admin = {
          policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = { type = "cluster" }
        }
      }
    }
  }

  kms_key_administrators = values(var.cluster_admin_principal_arns)

  cluster_addons = {
    coredns    = {}
    kube-proxy = {}
    vpc-cni = {
      before_compute = true
    }
    aws-ebs-csi-driver = {
      service_account_role_arn = module.ebs_csi_irsa.iam_role_arn
    }
  }

  eks_managed_node_groups = {
    default = {
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = var.node_instance_types
      capacity_type  = var.node_capacity_type

      min_size     = var.node_min_size
      desired_size = var.node_desired_size
      max_size     = var.node_max_size

      block_device_mappings = {
        xvda = {
          device_name = "/dev/xvda"
          ebs = {
            volume_size = 30
            volume_type = "gp3"
            encrypted   = true
          }
        }
      }
    }
  }

  tags = var.tags
}

################################################################################
# cert-manager DNS-01 IAM role (IRSA)
#
# One role per cluster: each trust policy names a single OIDC provider and a
# single service account, so a compromised cluster cannot use the other
# cluster's identity. The policy follows the cert-manager docs' least-privilege
# example: only TXT records named _acme-challenge.* in a single zone.
################################################################################
data "aws_iam_policy_document" "cert_manager_dns01" {
  statement {
    sid       = "GetChange"
    actions   = ["route53:GetChange"]
    resources = ["arn:aws:route53:::change/*"]
  }

  statement {
    sid       = "ListZones"
    actions   = ["route53:ListHostedZonesByName"]
    resources = ["*"]
  }

  statement {
    sid       = "ListRecordsInZone"
    actions   = ["route53:ListResourceRecordSets"]
    resources = [var.route53_zone_arn]
  }

  statement {
    sid       = "ManageAcmeChallengeTxtRecords"
    actions   = ["route53:ChangeResourceRecordSets"]
    resources = [var.route53_zone_arn]

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "route53:ChangeResourceRecordSetsRecordTypes"
      values   = ["TXT"]
    }

    condition {
      test     = "ForAllValues:StringLike"
      variable = "route53:ChangeResourceRecordSetsNormalizedRecordNames"
      values   = ["_acme-challenge.*"]
    }
  }
}

resource "aws_iam_policy" "cert_manager_dns01" {
  name        = "${var.name}-cert-manager-dns01"
  description = "cert-manager ACME DNS-01: manage _acme-challenge TXT records only"
  policy      = data.aws_iam_policy_document.cert_manager_dns01.json
  tags        = var.tags
}

module "cert_manager_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.52"

  role_name = "${var.name}-cert-manager"

  role_policy_arns = {
    dns01 = aws_iam_policy.cert_manager_dns01.arn
  }

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["${var.cert_manager_namespace}:${var.cert_manager_service_account}"]
    }
  }

  tags = var.tags
}
