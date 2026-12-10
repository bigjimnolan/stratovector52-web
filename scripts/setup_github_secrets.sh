#!/usr/bin/env bash
set -euo pipefail

GITHUB_REPO="${1:-${GITHUB_REPO:-}}"
DOMAIN_NAME="${DOMAIN_NAME:-}"
APP_NAME="${APP_NAME:-consulting-web}"
PROJECT_NAME="${PROJECT_NAME:-${APP_NAME}}"
ROLE_PREFIX="${ROLE_PREFIX:-ConsultingWeb}"
AWS_REGION="${AWS_REGION:-us-west-2}"
CREATE_OIDC_PROVIDER="${CREATE_OIDC_PROVIDER:-false}"
SITE_VERIFICATION_TXT="${SITE_VERIFICATION_TXT:-}"
MX_RECORD="${MX_RECORD:-}"
SPF_RECORD="${SPF_RECORD:-}"

if [ -z "${GITHUB_REPO}" ] || [ -z "${DOMAIN_NAME}" ]; then
  echo "[-] Error: GITHUB_REPO (arg 1 or env) and DOMAIN_NAME (env) are required."
  exit 1
fi

echo "================================================================"
echo "Configuring GitHub Actions Secrets & Variables for ${GITHUB_REPO}"
echo "Domain:     ${DOMAIN_NAME}"
echo "App Name:   ${APP_NAME}"
echo "AWS Region: ${AWS_REGION}"
echo "================================================================"

if ! command -v gh &>/dev/null; then
  echo "[-] Error: GitHub CLI ('gh') is not installed."
  exit 1
fi

if ! gh auth status &>/dev/null; then
  echo "[-] Error: GitHub CLI is not authenticated. Run 'gh auth login' first."
  exit 1
fi

if ! ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text 2>/dev/null); then
  echo "[-] Error: Unable to query AWS caller identity. Authenticate with AWS CLI first."
  exit 1
fi

ECR_ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_PREFIX}ECRDeployRole"
TF_ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_PREFIX}TFDeployRole"
TF_STATE_BUCKET="${APP_NAME}-tfstate-${ACCOUNT_ID}-${AWS_REGION}"
TF_LOCK_TABLE="${APP_NAME}-tf-lock"

# Secrets (account/IAM identifiers)
printf "%s" "${ECR_ROLE_ARN}"    | gh secret set AWS_DEPLOY_ROLE_ARN    --repo "${GITHUB_REPO}"
printf "%s" "${TF_ROLE_ARN}"     | gh secret set AWS_TF_DEPLOY_ROLE_ARN --repo "${GITHUB_REPO}"
printf "%s" "${TF_STATE_BUCKET}" | gh secret set TF_STATE_BUCKET        --repo "${GITHUB_REPO}"
printf "%s" "${TF_LOCK_TABLE}"   | gh secret set TF_LOCK_TABLE          --repo "${GITHUB_REPO}"

# Repository Variables (non-secret deployment configuration)
gh variable set DOMAIN_NAME  --body "${DOMAIN_NAME}"  --repo "${GITHUB_REPO}"
gh variable set APP_NAME     --body "${APP_NAME}"     --repo "${GITHUB_REPO}"
gh variable set PROJECT_NAME --body "${PROJECT_NAME}" --repo "${GITHUB_REPO}"
gh variable set ROLE_PREFIX          --body "${ROLE_PREFIX}"          --repo "${GITHUB_REPO}"
gh variable set AWS_REGION           --body "${AWS_REGION}"           --repo "${GITHUB_REPO}"
gh variable set CREATE_OIDC_PROVIDER --body "${CREATE_OIDC_PROVIDER}" --repo "${GITHUB_REPO}"
if [ -n "${SITE_VERIFICATION_TXT}" ]; then
  gh variable set SITE_VERIFICATION_TXT --body "${SITE_VERIFICATION_TXT}" --repo "${GITHUB_REPO}"
fi
if [ -n "${MX_RECORD}" ]; then
  gh variable set MX_RECORD --body "${MX_RECORD}" --repo "${GITHUB_REPO}"
fi
if [ -n "${SPF_RECORD}" ]; then
  gh variable set SPF_RECORD --body "${SPF_RECORD}" --repo "${GITHUB_REPO}"
fi

echo "[+] Configured GitHub Actions secrets & variables for ${GITHUB_REPO}:"
gh secret list --repo "${GITHUB_REPO}"
gh variable list --repo "${GITHUB_REPO}"
