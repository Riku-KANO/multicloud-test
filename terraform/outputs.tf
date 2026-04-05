output "app_url" {
  description = "Application URL (failover-enabled)"
  value       = "http://${module.dns.app_fqdn}"
}

output "aws_alb_url" {
  description = "AWS ALB direct URL"
  value       = "http://${module.aws.alb_dns_name}"
}

output "gcp_cloud_run_url" {
  description = "GCP Cloud Run direct URL"
  value       = module.gcp.cloud_run_url
}

output "route53_name_servers" {
  description = "Route 53 name servers (set these in your domain registrar)"
  value       = module.dns.name_servers
}

output "alb_security_group_id" {
  description = "ALB security group ID (for failover testing)"
  value       = module.aws.alb_security_group_id
}
