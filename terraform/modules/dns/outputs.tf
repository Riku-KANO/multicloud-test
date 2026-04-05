output "zone_id" {
  description = "Route 53 hosted zone ID"
  value       = aws_route53_zone.main.zone_id
}

output "name_servers" {
  description = "Name servers for the hosted zone"
  value       = aws_route53_zone.main.name_servers
}

output "app_fqdn" {
  description = "Application FQDN (app.<domain>)"
  value       = "app.${var.domain_name}"
}
