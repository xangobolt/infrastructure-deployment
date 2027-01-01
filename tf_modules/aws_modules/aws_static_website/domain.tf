locals {
  has_domain    = var.domain_name != ""
  custom_domain = local.has_domain && var.enable_custom_domain
  zone_id = !local.has_domain ? null : (
    var.create_hosted_zone ? aws_route53_zone.site[0].zone_id : data.aws_route53_zone.site[0].zone_id
  )
  dns_records = local.custom_domain ? {
    for pair in setproduct([var.domain_name, "www.${var.domain_name}"], ["A", "AAAA"]) :
    "${pair[0]}-${pair[1]}" => { name = pair[0], type = pair[1] }
  } : {}
}

resource "aws_route53_zone" "site" {
  count = local.has_domain && var.create_hosted_zone ? 1 : 0
  name  = var.domain_name
}

data "aws_route53_zone" "site" {
  count = local.has_domain && !var.create_hosted_zone ? 1 : 0
  name  = var.domain_name
}

# Must be in us-east-1 for CloudFront; the calling stack's provider is.
resource "aws_acm_certificate" "site" {
  count                     = local.custom_domain ? 1 : 0
  domain_name               = var.domain_name
  subject_alternative_names = ["www.${var.domain_name}"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "certificate_validation" {
  for_each = local.custom_domain ? {
    for option in aws_acm_certificate.site[0].domain_validation_options : option.domain_name => option
  } : {}

  zone_id         = local.zone_id
  name            = each.value.resource_record_name
  type            = each.value.resource_record_type
  records         = [each.value.resource_record_value]
  ttl             = 60
  allow_overwrite = true
}

resource "aws_acm_certificate_validation" "site" {
  count                   = local.custom_domain ? 1 : 0
  certificate_arn         = aws_acm_certificate.site[0].arn
  validation_record_fqdns = [for record in aws_route53_record.certificate_validation : record.fqdn]

  timeouts {
    create = "20m"
  }
}

resource "aws_route53_record" "site" {
  for_each = local.dns_records
  zone_id  = local.zone_id
  name     = each.value.name
  type     = each.value.type

  alias {
    name                   = aws_cloudfront_distribution.site.domain_name
    zone_id                = aws_cloudfront_distribution.site.hosted_zone_id
    evaluate_target_health = false
  }
}
