variable "domain_name" {
  description = "Apex domain of the site."
  type        = string
}

variable "create_hosted_zone" {
  description = "false if the Route 53 zone already exists (domain registered through Route 53)."
  type        = bool
}

variable "enable_custom_domain" {
  description = "Turn on once the registrar points at the zone's name servers."
  type        = bool
}

variable "spa_mode" {
  description = "true for a client-side-routed app, false for a multi-page static site."
  type        = bool
}

variable "notify_email" {
  description = "Inbox that receives website submissions."
  type        = string
}

variable "alert_email" {
  description = "Inbox that receives alerts when a website form fails."
  type        = string
}
