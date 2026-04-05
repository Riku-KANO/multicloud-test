variable "domain_name" {
  description = "Domain name for the failover (e.g., example.click)"
  type        = string
}

variable "alb_dns_name" {
  description = "AWS ALB DNS name"
  type        = string
}

variable "alb_zone_id" {
  description = "AWS ALB hosted zone ID"
  type        = string
}

variable "cloud_run_url" {
  description = "GCP Cloud Run service URL (https://...)"
  type        = string
}
