variable "name" {
  description = "Short site name, used to name resources (for example xmg-web)."
  type        = string
}

variable "bucket_name" {
  description = "Globally unique S3 bucket name for the built site."
  type        = string
}

variable "domain_name" {
  description = "Apex domain. Leave empty to serve from the *.cloudfront.net address."
  type        = string
  default     = ""
}

variable "create_hosted_zone" {
  description = "Create the Route 53 zone. Set to false if it already exists (Route 53 creates one when you register a domain there)."
  type        = bool
  default     = true
}

variable "enable_custom_domain" {
  description = "Attach the domain to CloudFront. Turn on only after the registrar points at the zone's name servers, or certificate validation will time out."
  type        = bool
  default     = false
}

variable "spa_mode" {
  description = "true: unknown paths return /index.html with 200 (client-side routing). false: /about serves /about/index.html, and unknown paths return /404.html with 404."
  type        = bool
  default     = false
}

variable "price_class" {
  description = "CloudFront price class."
  type        = string
  default     = "PriceClass_100"
}

variable "noncurrent_version_expiration_days" {
  description = "Days to keep replaced or deleted files for rollback."
  type        = number
  default     = 90
}

variable "github_repository" {
  description = "owner/name of the web code repo allowed to deploy (case-sensitive)."
  type        = string
}

variable "github_branch" {
  description = "Only branch allowed to deploy."
  type        = string
  default     = "main"
}

variable "deploy_role_permissions_boundary_arn" {
  description = "Permissions boundary for the deploy role, created by scripts/github-actions-bootstrap.yaml."
  type        = string
}
