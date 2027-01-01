output "bucket_name" {
  value = aws_s3_bucket.site.id
}

output "distribution_id" {
  value = aws_cloudfront_distribution.site.id
}

output "deploy_role_arn" {
  value = aws_iam_role.deploy.arn
}

output "url" {
  value = "https://${local.custom_domain ? var.domain_name : aws_cloudfront_distribution.site.domain_name}"
}

output "name_servers" {
  description = "Set these at the domain registrar."
  value = !local.has_domain ? [] : (
    var.create_hosted_zone ? aws_route53_zone.site[0].name_servers : data.aws_route53_zone.site[0].name_servers
  )
}

output "zone_id" {
  description = "Route 53 zone ID, or null without a domain."
  value       = local.zone_id
}
