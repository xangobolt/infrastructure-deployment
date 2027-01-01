# The domain's DMARC policy rejects unsigned mail, so SES signs as the domain itself.
resource "aws_sesv2_email_identity" "domain" {
  count          = var.enable_email ? 1 : 0
  email_identity = var.domain_name
}

resource "aws_route53_record" "ses_dkim" {
  count   = var.enable_email ? 3 : 0
  zone_id = var.zone_id
  name    = "${aws_sesv2_email_identity.domain[0].dkim_signing_attributes[0].tokens[count.index]}._domainkey.${var.domain_name}"
  type    = "CNAME"
  ttl     = 3600
  records = ["${aws_sesv2_email_identity.domain[0].dkim_signing_attributes[0].tokens[count.index]}.dkim.amazonses.com"]
}
