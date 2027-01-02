variable "name" {
  description = "Prefix for every resource (for example xmg-web). The pipeline's permissions expect xmg-web-*."
  type        = string
}

variable "allowed_origins" {
  description = "Site addresses whose pages may post forms."
  type        = list(string)
}

variable "notify_email" {
  description = "Inbox that receives submissions. Must be on domain_name, so it works while SES is in its sandbox."
  type        = string
}

variable "alert_email" {
  description = "Inbox that receives failure alerts. It must accept mail from outside the organization before it's set here: SNS stops sending to an address for 7 days after a bounce."
  type        = string
}

variable "domain_name" {
  description = "Domain the notification emails are sent from."
  type        = string
}

variable "zone_id" {
  description = "Route 53 zone of domain_name."
  type        = string
}

variable "enable_email" {
  description = "Email each submission. Turn on only once the domain uses this Route 53 zone, or SES cannot verify it. Submissions are saved either way."
  type        = bool
  default     = false
}

variable "role_permissions_boundary_arn" {
  description = "Permissions boundary for the function's role, created by scripts/github-actions-bootstrap.yaml."
  type        = string
}
