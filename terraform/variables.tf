variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "multicloud"
}

variable "domain_name" {
  description = "Domain name registered in Route 53 (e.g., example.click)"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-1"
}

variable "gcp_project_id" {
  description = "GCP project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast2"
}

variable "aws_container_image" {
  description = "Docker image URI for AWS ECS (ECR URL)"
  type        = string
}

variable "gcp_container_image" {
  description = "Docker image URI for GCP Cloud Run (Artifact Registry URL)"
  type        = string
}
