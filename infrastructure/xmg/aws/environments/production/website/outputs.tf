output "website_url" {
  value = module.website.url
}

output "name_servers" {
  description = "Set these at the domain registrar."
  value       = module.website.name_servers
}

output "web_repo_variables" {
  description = "GitHub Actions variables to set on xangobolt/xmg-web."
  value = {
    AWS_DEPLOY_ROLE_ARN        = module.website.deploy_role_arn
    S3_BUCKET                  = module.website.bucket_name
    CLOUDFRONT_DISTRIBUTION_ID = module.website.distribution_id
    PUBLIC_FORM_ENDPOINT       = module.forms.endpoint
  }
}
