# Setup Instructions (Everything Outside the Code)

Follow these steps to run the pilot locally, provision GCP with Terraform, and wire up keyless CI/CD in GitHub Actions.

---

## 1. Local Test (2 Minutes — No Cloud Needed)

### Option A: Using Docker Compose
```bash
docker compose up --build
```
### Option B: Using Maven
```bash
mvn test
mvn spring-boot:run
```

### Verify Spring Security + JWT with `curl`
1. **Public health check** (returns `200 OK`):
   ```bash
   curl http://localhost:8080/health
   ```
2. **Protected endpoint without token** (returns `403 Forbidden`):
   ```bash
   curl -i http://localhost:8080/api/erp/status
   ```
3. **Login to get a JWT** (built-in demo users: `operator`/`operator123` (`ROLE_USER`) and `admin`/`admin123` (`ROLE_ADMIN`)):
   ```bash
   TOKEN=$(curl -s -X POST http://localhost:8080/api/auth/login \
     -H "Content-Type: application/json" \
     -d '{"username":"admin","password":"admin123"}' | jq -r .token)
   ```
4. **Call protected endpoints with the JWT**:
   ```bash
   curl -H "Authorization: Bearer $TOKEN" http://localhost:8080/api/erp/status
   curl -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
     -d '{"item":"valve-42"}' http://localhost:8080/api/erp/orders
   ```

---

## 2. GCP Setup (Why GCP? Included in Utech JD + Great with Google Cloud Free/Pro Credits)

### Prerequisites on Your Machine
- Install **Google Cloud CLI (`gcloud`)**: https://cloud.google.com/sdk/docs/install
- Install **Terraform (>= 1.6)**: https://developer.hashicorp.com/terraform/install
- Authenticate locally:
  ```bash
  gcloud auth login
  gcloud config set project YOUR_GCP_PROJECT_ID
  gcloud auth application-default login
  ```
  *(Make sure billing is linked to `YOUR_GCP_PROJECT_ID` in the GCP Console.)*

### Step 1: Create Remote State Bucket for Terraform (Recommended)
```bash
gcloud storage buckets create gs://YOUR_GCP_PROJECT_ID-tf-state \
  --location=asia-southeast1 \
  --uniform-bucket-level-access
gcloud storage buckets update gs://YOUR_GCP_PROJECT_ID-tf-state --versioning
```
Then open `terraform/providers.tf`, uncomment the `backend "gcs"` block, and replace `YOUR_PROJECT_ID` with your actual GCP Project ID.

### Step 2: Provision Infrastructure with Terraform
```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your project_id and a strong 32+ char jwt_secret_value
# NEVER commit terraform.tfvars to Git!

terraform init
terraform plan
terraform apply
```
Note the outputs (`cloud_run_url`, `artifact_registry_repo`).

---

## 3. GitHub Actions CI/CD Setup (Keyless OIDC to GCP)

Instead of downloading long-lived JSON Service Account keys, configure **Workload Identity Federation**:

1. **Create a Deployer Service Account in GCP:**
   ```bash
   export PROJECT_ID="YOUR_GCP_PROJECT_ID"
   export PROJECT_NUMBER=$(gcloud projects describe $PROJECT_ID --format="value(projectNumber)")

   gcloud iam service-accounts create github-deployer --display-name="GitHub Actions Deployer"

   for ROLE in roles/run.admin roles/artifactregistry.writer roles/iam.serviceAccountUser; do
     gcloud projects add-iam-policy-binding $PROJECT_ID \
       --member="serviceAccount:github-deployer@${PROJECT_ID}.iam.gserviceaccount.com" \
       --role="$ROLE"
   done
   ```
2. **Create Workload Identity Pool & OIDC Provider:**
   ```bash
   gcloud iam workload-identity-pools create "github-pool" \
     --location="global" --display-name="GitHub Pool"

   gcloud iam workload-identity-pools providers create-oidc "github-provider" \
     --location="global" --workload-identity-pool="github-pool" \
     --display-name="GitHub Provider" \
     --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" \
     --attribute-condition="assertion.repository=='YOUR_GITHUB_USER/YOUR_REPO'" \
     --issuer-uri="https://token.actions.githubusercontent.com"

   gcloud iam service-accounts add-iam-policy-binding \
     "github-deployer@${PROJECT_ID}.iam.gserviceaccount.com" \
     --role="roles/iam.workloadIdentityUser" \
     --member="principalSet://iam.googleapis.com/projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/github-pool/attribute.repository/YOUR_GITHUB_USER/YOUR_REPO"
   ```
3. **Add 3 Secrets in GitHub (`Repo → Settings → Secrets and variables → Actions`):**
   - `GCP_PROJECT_ID`: `YOUR_GCP_PROJECT_ID`
   - `GCP_DEPLOYER_SA`: `github-deployer@YOUR_GCP_PROJECT_ID.iam.gserviceaccount.com`
   - `GCP_WORKLOAD_IDENTITY_PROVIDER`: `projects/PROJECT_NUMBER/locations/global/workloadIdentityPools/github-pool/providers/github-provider`

4. **Push to `main`:** GitHub Actions will run `mvn test`, build the Docker image, scan it with **Trivy**, push to **Artifact Registry**, and deploy to **Cloud Run**!
