terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.7"
    }
  }

  # The bucket is passed at init: -backend-config="bucket=<state bucket>"
  backend "s3" {
    key          = "prod/website"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = "us-east-1"
  default_tags {
    tags = {
      provisioner = "terraform"
      stack       = "xmg-prod-website"
      environment = "production"
      project     = "xmg-web"
    }
  }
}

data "aws_caller_identity" "current" {}

module "website" {
  source = "../../../../../../tf_modules/aws_modules/aws_static_website"

  name        = "xmg-web"
  bucket_name = "xmg-web-${data.aws_caller_identity.current.account_id}"

  domain_name          = var.domain_name
  create_hosted_zone   = var.create_hosted_zone
  enable_custom_domain = var.enable_custom_domain
  spa_mode             = var.spa_mode

  github_repository                    = "xangobolt/xmg-web"
  deploy_role_permissions_boundary_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/xmg-web-deploy-boundary"
}

module "forms" {
  source = "../../../../../../tf_modules/aws_modules/aws_form_api"

  name            = "xmg-web"
  allowed_origins = distinct([module.website.url, "https://${var.domain_name}"])
  notify_email    = var.notify_email
  alert_email     = var.alert_email
  domain_name     = var.domain_name
  zone_id         = module.website.zone_id

  # Both need the domain's DNS to be on Route 53 first.
  enable_email = var.enable_custom_domain

  role_permissions_boundary_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/xmg-web-forms-boundary"
}
