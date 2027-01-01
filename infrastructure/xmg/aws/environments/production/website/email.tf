# Google Workspace email. Copied from the live Squarespace DNS on 2026-12-28.
# These must exist in Route 53 before the registrar's name servers are switched.
resource "aws_route53_record" "mx" {
  zone_id = module.website.zone_id
  name    = var.domain_name
  type    = "MX"
  ttl     = 3600
  records = ["10 smtp.google.com."]
}

resource "aws_route53_record" "txt" {
  zone_id = module.website.zone_id
  name    = var.domain_name
  type    = "TXT"
  ttl     = 3600
  records = [
    "v=spf1 include:_spf.google.com -all",
    "google-site-verification=CLPJvhgiCgA3BKlWxN-0kzP75rnxTS_X5hh51ghORFg",
  ]
}

resource "aws_route53_record" "dkim" {
  zone_id = module.website.zone_id
  name    = "google._domainkey.${var.domain_name}"
  type    = "TXT"
  ttl     = 3600
  # DNS limits each string to 255 characters, so the key is sent as two.
  records = [join("\"\"", [
    "v=DKIM1;k=rsa;p=MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAnChIj7d4c0Uu0UUeuf5fs9IOiH71Ok5YIBTu1MnFa5lQYncFj5KEYLgLuXNP7rACWwjZzD9lSMpR5FU3jTosVs/DWP12plyEOxV2gPDSjMqptkcsMxYtcwOpNDgkAZHguz6BivC1NXB44NFaR2OJzbkyOxBRdQ1vFJaPz0MDSaz2LmEJzEj3jvbCiUNbGUiihB1",
    "1QLZhvGev9WFkYCUmiUYqk+dK3erO2buDEWHvM2YNnBpQyIMGLQz5hoBXhi77mWwBBrgg18mgZ4ecGQQi5hAaSiFGCZwFQeAcWgojep8ikTpOyP/sW3e9dLzwmNT8x+6PNrEBYFlVCUNgVZtg3QIDAQAB",
  ])]
}

resource "aws_route53_record" "dmarc" {
  zone_id = module.website.zone_id
  name    = "_dmarc.${var.domain_name}"
  type    = "TXT"
  ttl     = 3600
  records = ["v=DMARC1; p=reject; sp=reject; adkim=s; aspf=s"]
}
