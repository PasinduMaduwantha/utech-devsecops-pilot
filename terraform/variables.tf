variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP Region (asia-southeast1 is closest to Sri Lanka)"
  type        = string
  default     = "asia-southeast1"
}

variable "environment" {
  description = "Deployment environment (dev, staging, uat, prod)"
  type        = string
  default     = "prod"
}

variable "service_name" {
  description = "Cloud Run service name"
  type        = string
  default     = "utech-erp-pilot"
}

variable "container_image" {
  description = "Full Artifact Registry image URI (set after first CI/CD push or use placeholder)"
  type        = string
  default     = "us-docker.pkg.dev/cloudrun/container/hello"
}

variable "jwt_secret_value" {
  description = "JWT signing secret (>= 32 characters). Pass via TF_VAR_jwt_secret_value or tfvars (never commit!)"
  type        = string
  sensitive   = true
}
