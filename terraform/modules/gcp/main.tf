# ==============================================================================
# APIs
# ==============================================================================

resource "google_project_service" "run" {
  service            = "run.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "artifact_registry" {
  service            = "artifactregistry.googleapis.com"
  disable_on_destroy = false
}

# ==============================================================================
# Artifact Registry
# ==============================================================================

resource "google_artifact_registry_repository" "main" {
  location      = var.gcp_region
  repository_id = var.project_name
  format        = "DOCKER"

  depends_on = [google_project_service.artifact_registry]
}

# ==============================================================================
# Cloud Run
# ==============================================================================

resource "google_cloud_run_v2_service" "main" {
  name     = var.project_name
  location = var.gcp_region

  template {
    scaling {
      min_instance_count = 0
      max_instance_count = 2
    }

    containers {
      image = var.container_image

      ports {
        container_port = 8080
      }

      env {
        name  = "CLOUD_PROVIDER"
        value = "gcp"
      }
      env {
        name  = "CLOUD_REGION"
        value = var.gcp_region
      }

      resources {
        limits = {
          cpu    = "1"
          memory = "256Mi"
        }
      }
    }
  }

  depends_on = [google_project_service.run]
}

# Public access
resource "google_cloud_run_v2_service_iam_member" "public" {
  name     = google_cloud_run_v2_service.main.name
  location = google_cloud_run_v2_service.main.location
  role     = "roles/run.invoker"
  member   = "allUsers"
}
