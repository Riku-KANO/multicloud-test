# ==============================================================================
# Route 53 Hosted Zone
# ==============================================================================

resource "aws_route53_zone" "main" {
  name = var.domain_name
}

# ==============================================================================
# Health Check (monitors AWS ALB)
# ==============================================================================

resource "aws_route53_health_check" "aws_primary" {
  fqdn              = var.alb_dns_name
  port               = 80
  type               = "HTTP"
  resource_path      = "/health"
  failure_threshold  = 3
  request_interval   = 30
  measure_latency    = true

  tags = {
    Name = "aws-primary-health-check"
  }
}

# ==============================================================================
# Failover DNS Records
# ==============================================================================

# Use subdomain "app.<domain>" with CNAME failover so both records share the same type.
# Apex domains cannot use CNAME, so a subdomain is required.

locals {
  app_fqdn           = "app.${var.domain_name}"
  cloud_run_hostname = replace(var.cloud_run_url, "https://", "")
}

# PRIMARY record - points to AWS ALB
resource "aws_route53_record" "primary" {
  zone_id = aws_route53_zone.main.zone_id
  name    = local.app_fqdn
  type    = "CNAME"
  ttl     = 60

  failover_routing_policy {
    type = "PRIMARY"
  }

  records         = [var.alb_dns_name]
  set_identifier  = "primary-aws"
  health_check_id = aws_route53_health_check.aws_primary.id
}

# SECONDARY record - points to GCP Cloud Run
resource "aws_route53_record" "secondary" {
  zone_id = aws_route53_zone.main.zone_id
  name    = local.app_fqdn
  type    = "CNAME"
  ttl     = 60

  failover_routing_policy {
    type = "SECONDARY"
  }

  records        = [local.cloud_run_hostname]
  set_identifier = "secondary-gcp"
}
