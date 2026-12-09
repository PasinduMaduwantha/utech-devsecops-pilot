output "cloud_run_url" {
  description = "Live HTTPS URL of the deployed Cloud Run service"
  value       = google_cloud_run_v2_service.app.uri
}

output "artifact_registry_repo" {
  description = "Docker push URL"
  value       = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.docker_repo.repository_id}"
}

output "runtime_service_account" {
  description = "Least-privilege Service Account used by Cloud Run"
  value       = google_service_account.app_sa.email
}
