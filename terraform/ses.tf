# ==============================================================================
# Amazon SES Domain Verification, Easy DKIM & DMARC (Config-Driven)
# ==============================================================================
# Provisions automated SES domain identity and DKIM signing records in Route 53
# so the thin Node.js contact backend can send via the ECS Task IAM role without
# static SMTP credentials.
# ==============================================================================

# 1. SES Domain Identity (verifies all addresses @var.domain_name, e.g. noreply@ and info@)
resource "aws_ses_domain_identity" "main" {
  count  = var.enable_ses_sending ? 1 : 0
  domain = var.domain_name
}

# 2. Route 53 Verification TXT Record (_amazonses.<domain>)
resource "aws_route53_record" "ses_verification" {
  count = var.enable_ses_sending ? 1 : 0

  zone_id = data.aws_route53_zone.main.zone_id
  name    = "_amazonses.${var.domain_name}"
  type    = "TXT"
  ttl     = 300
  records = [aws_ses_domain_identity.main[0].verification_token]
}

# 3. Wait for Amazon SES to confirm DNS verification
resource "aws_ses_domain_identity_verification" "main" {
  count  = var.enable_ses_sending ? 1 : 0
  domain = aws_ses_domain_identity.main[0].id

  depends_on = [aws_route53_record.ses_verification]
}

# 4. Easy DKIM (3 CNAME records for cryptographic email signing)
resource "aws_ses_domain_dkim" "main" {
  count  = var.enable_ses_sending ? 1 : 0
  domain = aws_ses_domain_identity.main[0].domain
}

resource "aws_route53_record" "ses_dkim" {
  count = var.enable_ses_sending ? 3 : 0

  zone_id = data.aws_route53_zone.main.zone_id
  name    = "${aws_ses_domain_dkim.main[0].dkim_tokens[count.index]}._domainkey.${var.domain_name}"
  type    = "CNAME"
  ttl     = 300
  records = ["${aws_ses_domain_dkim.main[0].dkim_tokens[count.index]}.dkim.amazonses.com"]
}

# 5. DMARC Policy Record (_dmarc.<domain>)
resource "aws_route53_record" "dmarc" {
  count = var.enable_ses_sending ? 1 : 0

  zone_id = data.aws_route53_zone.main.zone_id
  name    = "_dmarc.${var.domain_name}"
  type    = "TXT"
  ttl     = 300
  records = ["v=DMARC1; p=${var.dmarc_policy}; adkim=r; aspf=r"]
}
