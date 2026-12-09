# DevSecOps Pilot Project — Spring Security 6 + CI/CD + Terraform (GCP)

A production-structured pilot demonstrating end-to-end **DevSecOps ownership**: securing a Spring Boot 3 microservice with stateless JWT authentication, containerizing it securely with Docker, scanning & deploying via CI/CD, and provisioning cloud infrastructure with Terraform on Google Cloud Platform (GCP).

---

## Architecture Overview

```
Developer Push (main)
   │
   ▼
GitHub Actions / Jenkins (CI/CD)
   ├─ 1. mvn test (Unit + MockMvc Security Tests)
   ├─ 2. docker build (Multi-stage, non-root JRE Alpine)
   ├─ 3. Trivy Image Scan (Fail on CRITICAL/HIGH CVEs)
   └─ 4. OIDC Keyless Auth → Push to GCP Artifact Registry → Deploy to Cloud Run
                                                                   │
Terraform (IaC + GCS Remote State)                                 ▼
   ├─ Enables APIs (Run, Artifact Registry, Secret Manager, IAM)   Cloud Run (HTTPS)
   ├─ Provisions Artifact Registry & Secret Manager (JWT_SECRET)   ├─ GET /health (Public)
   └─ Creates Least-Privilege Runtime Service Account              ├─ POST /api/auth/login (JWT)
                                                                   └─ /api/erp/** (JWT + RBAC)
```

---

## What Was Implemented

### 1. Application & Security (`src/`)
- **Spring Security 6 (`SecurityConfig.java`):**
  - Stateless session policy (`SessionCreationPolicy.STATELESS`) with CSRF disabled for token-based REST APIs.
  - Password hashing using **BCrypt** (`BCryptPasswordEncoder(12)`).
  - Role-based access control (RBAC): `/health` and `/api/auth/**` are public; `/api/erp/status` requires any authenticated user (`USER`/`ADMIN`); `POST /api/erp/orders` requires `ROLE_ADMIN`.
- **JWT Filter Chain (`JwtService.java`, `JwtAuthFilter.java`):**
  - Issues signed HS256 JWTs on `/api/auth/login` with username, roles, and expiration.
  - Validates `Authorization: Bearer <token>` on every request via `OncePerRequestFilter` and populates `SecurityContextHolder`.
- **Observability:** Spring Boot Actuator exposes `/actuator/health` and `/actuator/prometheus` for monitoring/alerting.
- **Automated Tests (`PilotApplicationTests.java`):** Verifies public `/health`, `403` on unauthenticated `/api/erp/status`, JWT login, and `403` when `ROLE_USER` attempts an `ADMIN`-only endpoint.

### 2. Containerization (`Dockerfile`, `docker-compose.yml`)
- **Multi-stage build:** Compiles with `maven:3.9-eclipse-temurin-17` and copies only the JAR into `eclipse-temurin:17-jre-alpine` (smaller image, fewer CVEs).
- **Non-root execution:** Runs as `appuser:appgroup` instead of `root`.
- **Healthcheck & JVM container tuning:** `-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0`.

### 3. DevSecOps CI/CD (`.github/workflows/ci-cd.yml` & `Jenkinsfile`)
- Runs automated tests before building the container.
- Integrates **Trivy** container vulnerability scanning (`exit-code: 1` on `CRITICAL`/`HIGH`).
- Authenticates to GCP via **Workload Identity Federation (OIDC)** — zero static service account JSON keys stored in GitHub.

### 4. Infrastructure as Code (`terraform/`)
- **`providers.tf`:** Configures Google provider and GCS remote state bucket for team locking.
- **`main.tf`:** Enables required GCP APIs, creates an Artifact Registry Docker repo, provisions a **Secret Manager** secret for `JWT_SECRET`, creates a dedicated least-privilege runtime **Service Account** (`roles/secretmanager.secretAccessor` only), and deploys **Cloud Run v2** with a `/health` liveness probe.

---

## How to Use This in Your Interview
When asked about **DevSecOps, Spring Security, CI/CD, or Terraform**, walk through this exact flow:
1. *"I keep security shift-left: Spring Security 6 stateless JWT + BCrypt + RBAC at the app layer, non-root multi-stage Dockerfiles, and Trivy scanning in CI."*
2. *"In CI/CD, I use OIDC Workload Identity Federation so GitHub Actions never stores static cloud keys, and secrets like `JWT_SECRET` live in Secret Manager."*
3. *"For IaC, Terraform provisions the Artifact Registry, Secret Manager, least-privilege IAM Service Account, and Cloud Run with remote state in GCS."*

See [SETUP_INSTRUCTIONS.md](./SETUP_INSTRUCTIONS.md) to run locally or deploy to GCP.
