# ==============================================================================
# AWS Module - ECS Fargate + ALB (Tokyo)
# ==============================================================================

module "aws" {
  source = "./modules/aws"

  project_name    = var.project_name
  aws_region      = var.aws_region
  container_image = var.aws_container_image
}

# ==============================================================================
# GCP Module - Cloud Run (Osaka)
# ==============================================================================

module "gcp" {
  source = "./modules/gcp"

  project_name   = var.project_name
  gcp_project_id = var.gcp_project_id
  gcp_region     = var.gcp_region
  container_image = var.gcp_container_image
}

# ==============================================================================
# DNS Module - Route 53 Failover
# ==============================================================================

module "dns" {
  source = "./modules/dns"

  domain_name    = var.domain_name
  alb_dns_name   = module.aws.alb_dns_name
  alb_zone_id    = module.aws.alb_zone_id
  cloud_run_url  = module.gcp.cloud_run_url
}
