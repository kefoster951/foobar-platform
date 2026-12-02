# Public DNS for the API. It lives here, not in deploy/, because the records
# point at each cluster's Traefik NLB (owned by this layer) and the shared
# api.<zone> record needs both clusters at once.
#
#   us.api.<zone>  -> US NLB          (pin a region)
#   eu.api.<zone>  -> EU NLB
#   api.<zone>     -> latency-based between the two, each answer withdrawn
#                     while its region's health check fails (failover)

provider "aws" {
  alias  = "us"
  region = local.infra.us.region
}

provider "aws" {
  alias  = "eu"
  region = local.infra.eu.region
}

data "aws_route53_zone" "api" {
  provider = aws.us
  name     = local.dns_zone_name
}

# The alias target needs the NLB's canonical hosted zone ID, so look each NLB
# up by name (the first label of its DNS name).
data "aws_lb" "us" {
  provider = aws.us
  name     = split("-", module.us.ingress_lb_hostname)[0]
}

data "aws_lb" "eu" {
  provider = aws.eu
  name     = split("-", module.eu.ingress_lb_hostname)[0]
}

locals {
  api_fqdn = local.infra.api_fqdn

  regions = {
    us = { aws_region = local.infra.us.region, fqdn = local.infra.us.regional_api_fqdn, lb = data.aws_lb.us }
    eu = { aws_region = local.infra.eu.region, fqdn = local.infra.eu.regional_api_fqdn, lb = data.aws_lb.eu }
  }
}

# Regional names: always answer with that region, healthy or not.
resource "aws_route53_record" "regional" {
  for_each = local.regions
  provider = aws.us

  zone_id = data.aws_route53_zone.api.zone_id
  name    = each.value.fqdn
  type    = "A"

  alias {
    name                   = each.value.lb.dns_name
    zone_id                = each.value.lb.zone_id
    evaluate_target_health = true
  }
}

# End-to-end check from Route53's global checkers: DNS -> NLB -> Traefik
# (SNI) -> app. Uses the regional name so SNI routes to that region's app.
resource "aws_route53_health_check" "api" {
  for_each = local.regions
  provider = aws.us

  type              = "HTTPS"
  fqdn              = each.value.fqdn
  port              = 443
  resource_path     = "/health"
  enable_sni        = true
  request_interval  = 30
  failure_threshold = 3

  tags = { Name = "foobar-api-${each.key}" }
}

# Global name: Route53 answers with the lowest-latency healthy region.
resource "aws_route53_record" "api" {
  for_each = local.regions
  provider = aws.us

  zone_id        = data.aws_route53_zone.api.zone_id
  name           = local.api_fqdn
  type           = "A"
  set_identifier = each.key

  latency_routing_policy {
    region = each.value.aws_region
  }

  health_check_id = aws_route53_health_check.api[each.key].id

  alias {
    name                   = each.value.lb.dns_name
    zone_id                = each.value.lb.zone_id
    evaluate_target_health = true
  }
}
