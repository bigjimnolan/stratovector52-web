# ==============================================================================
# Terraform Backend Configuration: Remote State in AWS S3 with DynamoDB Locking
# ==============================================================================
# Partial backend configuration — keeps account-specific bucket names out of
# public Git history.
#
# Local initialization:
#   1. make tf-bootstrap   (creates S3 bucket + DynamoDB table + terraform/backend.hcl)
#   2. make tf-init        (runs terraform init -backend-config=backend.hcl)
#
# CI/CD initialization:
#   terraform init \
#     -backend-config="bucket=$TF_STATE_BUCKET" \
#     -backend-config="dynamodb_table=$TF_LOCK_TABLE" \
#     -backend-config="region=us-west-2" \
#     -backend-config="key=prod/terraform.tfstate" \
#     -backend-config="encrypt=true"
# ==============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {}
}
