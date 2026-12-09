terraform {
  required_version = ">= 1.6.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }

  # Uncomment after creating your GCS state bucket (see SETUP_INSTRUCTIONS.md)
  # backend "gcs" {
  #   bucket = "YOUR_PROJECT_ID-tf-state"
  #   prefix = "utech-pilot/prod"
  # }
}

provider "google" {
  project = var.project_id
  region  = var.region
}
