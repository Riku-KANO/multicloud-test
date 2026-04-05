variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "multicloud"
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

variable "container_image" {
  description = "Docker image URI for Cloud Run"
  type        = string
}
