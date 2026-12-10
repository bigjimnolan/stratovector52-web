# Load optional local deployment configuration (.env is gitignored)
-include .env
export

APP_NAME     ?= consulting-web
PROJECT_NAME ?= $(APP_NAME)
ROLE_PREFIX  ?= ConsultingWeb
IMAGE_NAME   ?= $(APP_NAME)
TAG          ?= latest
PORT         ?= 8080
AWS_REGION   ?= us-west-2
DOMAIN_NAME           ?=
GITHUB_REPO           ?=
CREATE_OIDC_PROVIDER  ?= false
SITE_VERIFICATION_TXT ?=
MX_RECORD             ?=
SPF_RECORD            ?=
TF_IMAGE              ?= hashicorp/terraform:1.10

PROJECT_ROOT := $(PWD)
AWS_DIR      := $(HOME)/.aws

# Containerized Terraform runner (zero host Terraform binary required; preserves host UID/GID)
TF_RUN = bash -c 'eval $$(aws configure export-credentials --format env 2>/dev/null || true); \
	docker run --rm \
		-u "$$(id -u):$$(id -g)" \
		-v "$(PROJECT_ROOT):/workspace" \
		-v "$(AWS_DIR):/tmp/.aws:ro" \
		-e HOME=/tmp \
		-e AWS_ACCESS_KEY_ID="$$AWS_ACCESS_KEY_ID" \
		-e AWS_SECRET_ACCESS_KEY="$$AWS_SECRET_ACCESS_KEY" \
		-e AWS_SESSION_TOKEN="$$AWS_SESSION_TOKEN" \
		-e AWS_REGION="$(AWS_REGION)" \
		-e AWS_DEFAULT_REGION="$(AWS_REGION)" \
		-e TF_VAR_aws_region="$(AWS_REGION)" \
		-e TF_VAR_app_name="$(APP_NAME)" \
		-e TF_VAR_project_name="$(PROJECT_NAME)" \
		-e TF_VAR_role_prefix="$(ROLE_PREFIX)" \
		-e TF_VAR_create_oidc_provider="$(CREATE_OIDC_PROVIDER)" \
		-e TF_VAR_site_verification_txt="$(SITE_VERIFICATION_TXT)" \
		-e TF_VAR_mx_record="$(MX_RECORD)" \
		-e TF_VAR_spf_record="$(SPF_RECORD)" \
		$(if $(DOMAIN_NAME),-e TF_VAR_domain_name="$(DOMAIN_NAME)",) \
		$(if $(GITHUB_REPO),-e TF_VAR_github_repo="$(GITHUB_REPO)",) \
		-w /workspace/terraform \
		$(TF_IMAGE) "$$@"' bash

.PHONY: help build run run-interactive stop logs status smoke-test post-deploy-test clean \
        tf-bootstrap tf-init tf-fmt tf-validate tf-plan tf-apply tf-output tf-destroy \
        push-ecr setup-github-oidc setup-github-secrets setup-github-permissions

help:
	@echo "================================================================"
	@echo "Automated Container & Terraform Cloud Stack (Config-Driven)"
	@echo "================================================================"
	@echo "Configure DOMAIN_NAME, APP_NAME, GITHUB_REPO via .env (see .env.example)"
	@echo "or pass them as Make arguments, e.g.:"
	@echo "  make DOMAIN_NAME=example.com GITHUB_REPO=owner/repo tf-plan"
	@echo "----------------------------------------------------------------"
	@echo "Local Container Workflow (Nginx + Thin Node.js Contact Backend):"
	@echo "  make build              - Build hardened non-root container"
	@echo "  make run                - Run locally on http://localhost:$(PORT)"
	@echo "  make run-interactive    - Run in foreground with attached logs"
	@echo "  make stop               - Stop and remove running local container"
	@echo "  make logs               - Tail live container logs"
	@echo "  make status             - Check container process and health status"
	@echo "  make smoke-test         - Run synthetic HTTP, header & /api/contact probes locally"
	@echo "  make post-deploy-test   - Run synthetic probes against https://\$$DOMAIN_NAME"
	@echo "  make clean              - Stop container and remove local image"
	@echo "----------------------------------------------------------------"
	@echo "Containerized Terraform ($(TF_IMAGE)):"
	@echo "  make tf-bootstrap       - Provision S3 state bucket, DynamoDB lock table & backend.hcl"
	@echo "  make tf-init            - Initialize Terraform with remote S3 backend"
	@echo "  make tf-fmt             - Verify Terraform formatting"
	@echo "  make tf-validate        - Validate Terraform syntax (backend-agnostic)"
	@echo "  make tf-plan            - Generate Terraform execution plan"
	@echo "  make tf-apply           - Apply Terraform infrastructure to AWS ($(AWS_REGION))"
	@echo "  make tf-output          - Display Terraform outputs"
	@echo "  make tf-destroy         - Tear down AWS resources managed by Terraform"
	@echo "  make push-ecr           - Build, tag, push image to ECR & roll ECS service"
	@echo "----------------------------------------------------------------"
	@echo "CI/CD & GitHub OIDC:"
	@echo "  make setup-github-oidc        - Configure AWS OIDC provider & scoped deploy roles"
	@echo "  make setup-github-secrets     - Configure GitHub Actions secrets & variables via gh CLI"
	@echo "  make setup-github-permissions - Run both OIDC and GitHub secrets/vars setup"
	@echo "================================================================"

build:
	@echo "[+] Building $(IMAGE_NAME):$(TAG) inside Docker..."
	@docker build -t $(IMAGE_NAME):$(TAG) .

run: stop
	@echo "[+] Starting $(IMAGE_NAME) on http://localhost:$(PORT) (EMAIL_TRANSPORT=log)..."
	@docker run -d --rm -p $(PORT):8080 \
		-e EMAIL_TRANSPORT=log \
		--name $(IMAGE_NAME) $(IMAGE_NAME):$(TAG)
	@echo "[+] Ready at http://localhost:$(PORT) (readiness probe: http://localhost:$(PORT)/readyz)"

run-interactive: stop
	@echo "[+] Starting $(IMAGE_NAME) interactively on http://localhost:$(PORT)..."
	@docker run --rm -it -p $(PORT):8080 \
		-e EMAIL_TRANSPORT=log \
		--name $(IMAGE_NAME) $(IMAGE_NAME):$(TAG)

stop:
	@docker stop $(IMAGE_NAME) 2>/dev/null || true

logs:
	@docker logs -f $(IMAGE_NAME)

status:
	@docker ps --filter "name=$(IMAGE_NAME)"

smoke-test:
	@./scripts/post_deploy_test.sh "http://127.0.0.1:$(PORT)"

post-deploy-test:
	@if [ -z "$(DOMAIN_NAME)" ]; then \
		echo "[-] Error: DOMAIN_NAME is not set. Set DOMAIN_NAME in .env or pass DOMAIN_NAME=example.com"; exit 1; \
	fi
	@./scripts/post_deploy_test.sh "https://$(DOMAIN_NAME)"

clean: stop
	@docker rmi $(IMAGE_NAME):$(TAG) 2>/dev/null || true

tf-bootstrap:
	@echo "[+] Checking AWS Caller Identity in $(AWS_REGION)..."
	@ACCOUNT_ID=$$(aws sts get-caller-identity --query Account --output text 2>/dev/null); \
	if [ -z "$$ACCOUNT_ID" ]; then \
		echo "[-] Error: Unable to determine AWS Account ID. Verify AWS credentials."; \
		exit 1; \
	fi; \
	BUCKET_NAME="$(APP_NAME)-tfstate-$${ACCOUNT_ID}-$(AWS_REGION)"; \
	TABLE_NAME="$(APP_NAME)-tf-lock"; \
	echo "[+] Account ID:   $$ACCOUNT_ID"; \
	echo "[+] State Bucket: $$BUCKET_NAME"; \
	echo "[+] Lock Table:   $$TABLE_NAME"; \
	if ! aws s3api head-bucket --bucket "$$BUCKET_NAME" --region $(AWS_REGION) 2>/dev/null; then \
		echo "[+] Creating hardened S3 state bucket: $$BUCKET_NAME..."; \
		aws s3api create-bucket \
			--bucket "$$BUCKET_NAME" \
			--region $(AWS_REGION) \
			--create-bucket-configuration LocationConstraint=$(AWS_REGION); \
		aws s3api put-bucket-versioning \
			--bucket "$$BUCKET_NAME" \
			--versioning-configuration Status=Enabled; \
		aws s3api put-bucket-encryption \
			--bucket "$$BUCKET_NAME" \
			--server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'; \
		aws s3api put-public-access-block \
			--bucket "$$BUCKET_NAME" \
			--public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"; \
	else \
		echo "[+] S3 state bucket already exists: $$BUCKET_NAME"; \
	fi; \
	if ! aws dynamodb describe-table --table-name "$$TABLE_NAME" --region $(AWS_REGION) 2>/dev/null; then \
		echo "[+] Creating DynamoDB lock table: $$TABLE_NAME..."; \
		aws dynamodb create-table \
			--table-name "$$TABLE_NAME" \
			--attribute-definitions AttributeName=LockID,AttributeType=S \
			--key-schema AttributeName=LockID,KeyType=HASH \
			--billing-mode PAY_PER_REQUEST \
			--region $(AWS_REGION); \
	else \
		echo "[+] DynamoDB lock table already exists: $$TABLE_NAME"; \
	fi; \
	printf 'bucket         = "%s"\nkey            = "prod/terraform.tfstate"\nregion         = "%s"\ndynamodb_table = "%s"\nencrypt        = true\n' \
		"$$BUCKET_NAME" "$(AWS_REGION)" "$$TABLE_NAME" > terraform/backend.hcl; \
	echo "[+] Generated terraform/backend.hcl"

tf-init:
	@if [ ! -f terraform/backend.hcl ]; then \
		echo "[-] Missing terraform/backend.hcl. Run 'make tf-bootstrap' first."; exit 1; \
	fi
	@$(TF_RUN) init -backend-config=backend.hcl

tf-fmt:
	@$(TF_RUN) fmt -check -diff

tf-validate:
	@$(TF_RUN) init -backend=false
	@$(TF_RUN) validate

tf-plan:
	@$(TF_RUN) plan

tf-apply:
	@$(TF_RUN) apply -auto-approve

tf-output:
	@$(TF_RUN) output

tf-destroy:
	@$(TF_RUN) destroy -auto-approve

push-ecr: build
	@ECR_URL=$$($(TF_RUN) output -raw ecr_repository_url 2>/dev/null); \
	if [ -z "$$ECR_URL" ]; then \
		echo "[-] Error: ECR repository URL not found. Run 'make tf-apply' first."; exit 1; \
	fi; \
	aws ecr get-login-password --region $(AWS_REGION) | docker login --username AWS --password-stdin "$$ECR_URL"; \
	docker tag $(IMAGE_NAME):$(TAG) "$$ECR_URL:latest"; \
	docker push "$$ECR_URL:latest"; \
	CLUSTER_NAME=$$($(TF_RUN) output -raw ecs_cluster_name); \
	SERVICE_NAME=$$($(TF_RUN) output -raw ecs_service_name); \
	aws ecs update-service --cluster "$$CLUSTER_NAME" --service "$$SERVICE_NAME" --force-new-deployment --region $(AWS_REGION)

setup-github-oidc:
	@if [ -z "$(GITHUB_REPO)" ]; then \
		echo "[-] Error: GITHUB_REPO is required (set in .env or pass GITHUB_REPO=owner/repo)"; exit 1; \
	fi
	@APP_NAME="$(APP_NAME)" ROLE_PREFIX="$(ROLE_PREFIX)" AWS_REGION="$(AWS_REGION)" \
		bash scripts/setup_github_oidc.sh "$(GITHUB_REPO)"

setup-github-secrets:
	@if [ -z "$(GITHUB_REPO)" ] || [ -z "$(DOMAIN_NAME)" ]; then \
		echo "[-] Error: GITHUB_REPO and DOMAIN_NAME are required (set in .env or pass on CLI)"; exit 1; \
	fi
	@APP_NAME="$(APP_NAME)" PROJECT_NAME="$(PROJECT_NAME)" ROLE_PREFIX="$(ROLE_PREFIX)" \
		AWS_REGION="$(AWS_REGION)" DOMAIN_NAME="$(DOMAIN_NAME)" \
		CREATE_OIDC_PROVIDER="$(CREATE_OIDC_PROVIDER)" \
		SITE_VERIFICATION_TXT="$(SITE_VERIFICATION_TXT)" \
		MX_RECORD="$(MX_RECORD)" \
		SPF_RECORD="$(SPF_RECORD)" \
		bash scripts/setup_github_secrets.sh "$(GITHUB_REPO)"

setup-github-permissions: setup-github-oidc setup-github-secrets
