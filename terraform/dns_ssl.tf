# ==============================================================================
# DNS & TLS Configuration (Route 53 & AWS Certificate Manager)
# ==============================================================================

# 1. Route 53 Public Hosted Zone Lookup for var.domain_name
data "aws_route53_zone" "main" {
  name         = var.domain_name
  private_zone = false
}

# 2. Public SSL/TLS Wildcard Certificate in ACM
resource "aws_acm_certificate" "cert" {
  domain_name               = var.domain_name
  subject_alternative_names = ["*.${var.domain_name}"]
  validation_method         = "DNS"

  tags = {
    Name = "${var.app_name}-ssl-cert"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# 3. Automated DNS Validation Records in Route 53
resource "aws_route53_record" "cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.cert.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = data.aws_route53_zone.main.zone_id
}

# 4. Certificate Validation Waiter
resource "aws_acm_certificate_validation" "cert" {
  certificate_arn         = aws_acm_certificate.cert.arn
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
}

# 5. Route 53 Alias Record for Apex Domain -> ALB
resource "aws_route53_record" "apex" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = aws_lb.main.dns_name
    zone_id                = aws_lb.main.zone_id
    evaluate_target_health = true
  }
}

# 6. Route 53 Alias Record for www Subdomain -> ALB
resource "aws_route53_record" "www" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = "www.${var.domain_name}"
  type    = "A"

  alias {
    name                   = aws_lb.main.dns_name
    zone_id                = aws_lb.main.zone_id
    evaluate_target_health = true
  }
}

# 7. Optional Apex TXT Records (Site Verification, SPF, etc. — Config-Driven)
locals {
  effective_spf = var.spf_record != "" ? var.spf_record : (var.enable_ses_sending ? "v=spf1 include:amazonses.com ~all" : "")

  apex_txt_values = distinct(compact(concat(
    var.apex_txt_records,
    var.site_verification_txt != "" ? [var.site_verification_txt] : [],
    local.effective_spf != "" ? [local.effective_spf] : []
  )))
}

resource "aws_route53_record" "apex_txt" {
  count = length(local.apex_txt_values) > 0 ? 1 : 0

  zone_id = data.aws_route53_zone.main.zone_id
  name    = var.domain_name
  type    = "TXT"
  ttl     = 300
  records = local.apex_txt_values
}

# 8. Optional Apex MX Records (Inbound Email Routing — Config-Driven)
locals {
  apex_mx_values = distinct(compact(concat(
    var.mx_records,
    var.mx_record != "" ? [var.mx_record] : []
  )))
}

resource "aws_route53_record" "apex_mx" {
  count = length(local.apex_mx_values) > 0 ? 1 : 0

  zone_id = data.aws_route53_zone.main.zone_id
  name    = var.domain_name
  type    = "MX"
  ttl     = 300
  records = local.apex_mx_values
}
