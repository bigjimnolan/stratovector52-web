# StratoVector 52 — Website & Automated Cloud Stack

Marketing website for **StratoVector 52** backed by a hardened non-root **Nginx reverse proxy + thin Node.js contact forwarding API**, deployed via parameterized Terraform IaC and decoupled GitHub Actions OIDC pipelines.

## Architecture Highlights
- **Frontend**: Pure HTML5, CSS3, and vanilla ES6 JS (`index.html`, `css/`, `js/`, `assets/`) with zero `mailto:` links—the contact form submits directly to `POST /api/contact`.
- **Thin Node.js Backend (`server/index.js`)**: Runs strictly on loopback (`127.0.0.1:3000`) behind Nginx (`:8080`). Validates requests, filters bots via honeypot, enforces per-IP rate limiting, and forwards inquiries via **Amazon SESv2** using the ECS Task IAM Role (`EMAIL_TRANSPORT=ses` in AWS; `EMAIL_TRANSPORT=log` locally/CI).
- **Config-Driven Infrastructure**: Zero domains are hardcoded inside `terraform/`, `.github/workflows/`, `Makefile`, `scripts/`, `Dockerfile`, or `nginx/`. Supply your target domain (`DOMAIN_NAME`) via `.env`, `terraform/terraform.tfvars`, or GitHub Actions repository variables.

## Local Development (Zero Host Dependencies)
```bash
make build       # Build multi-stage non-root Nginx + Node 22 container
make run         # Run locally on http://localhost:8080 (EMAIL_TRANSPORT=log)
make smoke-test  # Run all 10 synthetic HTTP, security header & /api/contact probes
make stop        # Stop local container
```

## AWS Authentication (Zero Static Keys)

This stack avoids long-lived IAM access keys in both local workflows and CI/CD:

### 1. Local Workstation (Initial Bootstrap & Manual Runs)
Authenticate on your host with short-lived credentials using your preferred AWS CLI method:
```bash
# Option A: AWS IAM Identity Center (SSO) — recommended
aws sso login --profile <your-profile>
export AWS_PROFILE=<your-profile>

# Option B: AWS CLI console login / assumed STS session
aws login

# Verify your active identity before running Terraform
aws sts get-caller-identity
```
How `Makefile` passes credentials into containerized Terraform:
- `TF_RUN` evaluates `aws configure export-credentials --format env` on the host and injects the resolved short-lived `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, and `AWS_SESSION_TOKEN` directly into the `hashicorp/terraform` container (and mounts `~/.aws` read-only as fallback).
- Nothing is written to `.env`, Git, or container layers.

### 2. GitHub Actions CI/CD (Passwordless OIDC Federation)
Automated deployments (`deploy-infra.yml` and `deploy-app.yml`) never store AWS access keys in GitHub:
- Workflows request a short-lived OIDC JWT (`permissions: id-token: write`) from `token.actions.githubusercontent.com` and exchange it via `aws-actions/configure-aws-credentials@v4` for temporary STS credentials.
- Trust policies are locked strictly to your repository (`repo:<owner>/<repo>:*`) and split across two least-privilege roles:
  - **`AWS_DEPLOY_ROLE_ARN`** (`<ROLE_PREFIX>ECRDeployRole`): scoped to ECR push + ECS task/service updates only.
  - **`AWS_TF_DEPLOY_ROLE_ARN`** (`<ROLE_PREFIX>TFDeployRole`): scoped to Terraform infrastructure applies.
- For greenfield AWS accounts without an existing GitHub OIDC provider, set `create_oidc_provider = true` in `terraform/terraform.tfvars` (or run `make setup-github-oidc` once before `make tf-apply`).

## Production Provisioning Runbook (AWS)
1. Authenticate to AWS locally (`aws sso login` or `aws login`) and verify `aws sts get-caller-identity`.
2. Configure local deployment variables (gitignored):
   ```bash
   cp .env.example .env
   # Edit .env and set DOMAIN_NAME, APP_NAME, PROJECT_NAME, ROLE_PREFIX, GITHUB_REPO
   ```
   *(Optionally also copy `terraform/terraform.tfvars.example` to `terraform/terraform.tfvars`.)*
3. Verify your Route 53 public hosted zone and Amazon SES sending identity (`noreply@<DOMAIN_NAME>` or domain identity) exist in AWS.
4. Provision remote state & deploy:
   ```bash
   make tf-bootstrap              # Creates encrypted S3 state bucket, DynamoDB lock table & backend.hcl
   make tf-init                   # Initializes remote state backend
   make tf-plan                   # Inspect planned AWS resources
   make tf-apply                  # Provisions VPC, ALB (TLS 1.3), ACM, Route 53, ECR, ECS, SES policy & OIDC roles
   make push-ecr                  # Builds & pushes initial container image to ECR
   make post-deploy-test          # Verifies https://$DOMAIN_NAME (Nginx + Node API)
   ```
5. Wire GitHub Actions OIDC secrets & deployment variables:
   ```bash
   make setup-github-secrets
   ```
