#!/usr/bin/env bash
set -euo pipefail

GITHUB_REPO="${1:-${GITHUB_REPO:-}}"
if [ -z "${GITHUB_REPO}" ]; then
  echo "[-] Error: GITHUB_REPO is required (pass as arg 1 or set GITHUB_REPO=owner/repo)."
  exit 1
fi

APP_NAME="${APP_NAME:-consulting-web}"
ROLE_PREFIX="${ROLE_PREFIX:-ConsultingWeb}"
ECR_ROLE_NAME="${2:-${ROLE_PREFIX}ECRDeployRole}"
TF_ROLE_NAME="${3:-${ROLE_PREFIX}TFDeployRole}"
AWS_REGION="${AWS_REGION:-us-west-2}"

echo "================================================================"
echo "Configuring AWS IAM OIDC for GitHub Actions"
echo "Target Repository: ${GITHUB_REPO}"
echo "App Name:          ${APP_NAME}"
echo "ECR Deploy Role:   ${ECR_ROLE_NAME}"
echo "TF Deploy Role:    ${TF_ROLE_NAME}"
echo "Region:            ${AWS_REGION}"
echo "================================================================"

if ! ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text 2>/dev/null); then
  echo "[-] Error: Unable to query AWS caller identity. Authenticate with AWS CLI first."
  exit 1
fi
echo "[+] Detected AWS Account ID: ${ACCOUNT_ID}"

OIDC_ARN="arn:aws:iam::${ACCOUNT_ID}:oidc-provider/token.actions.githubusercontent.com"
if ! aws iam get-open-id-connect-provider --open-id-connect-provider-arn "${OIDC_ARN}" &>/dev/null; then
  echo "[+] Creating GitHub Actions OIDC identity provider..."
  aws iam create-open-id-connect-provider \
    --url "https://token.actions.githubusercontent.com" \
    --client-id-list "sts.amazonaws.com" \
    --thumbprint-list "6938fd4d98bab03faadb97b34396831e3780aea1" "1c58a3a8518e8759bf075b76b750d4f8d264fcd9"
else
  echo "[+] Reusing existing GitHub Actions OIDC provider: ${OIDC_ARN}"
fi

TMP_TRUST=$(mktemp)
trap 'rm -f "${TMP_TRUST}"' EXIT

cat <<EOF_TRUST > "${TMP_TRUST}"
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": { "Federated": "${OIDC_ARN}" },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
        },
        "StringLike": {
          "token.actions.githubusercontent.com:sub": [
            "repo:${GITHUB_REPO}:*",
            "repo:${GITHUB_REPO%%/*}*${GITHUB_REPO#*/}*:*"
          ]
        }
      }
    }
  ]
}
EOF_TRUST

ensure_role() {
  local role_name="$1"
  local description="$2"
  if aws iam get-role --role-name "${role_name}" &>/dev/null; then
    echo "[+] Updating trust policy for ${role_name}..."
    aws iam update-assume-role-policy --role-name "${role_name}" --policy-document "file://${TMP_TRUST}"
  else
    echo "[+] Creating IAM role ${role_name}..."
    aws iam create-role \
      --role-name "${role_name}" \
      --assume-role-policy-document "file://${TMP_TRUST}" \
      --description "${description}" >/dev/null
  fi
}

ensure_role "${ECR_ROLE_NAME}" "Scoped GitHub Actions OIDC role for ${APP_NAME} ECR/ECS deploys"
ensure_role "${TF_ROLE_NAME}" "Scoped GitHub Actions OIDC role for ${APP_NAME} Terraform applies"

TMP_ECR_POLICY=$(mktemp)
cat <<EOF_PERM > "${TMP_ECR_POLICY}"
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ECRAuthToken",
      "Effect": "Allow",
      "Action": ["ecr:GetAuthorizationToken"],
      "Resource": "*"
    },
    {
      "Sid": "ECRPushPull",
      "Effect": "Allow",
      "Action": [
        "ecr:BatchCheckLayerAvailability",
        "ecr:GetDownloadUrlForLayer",
        "ecr:BatchGetImage",
        "ecr:PutImage",
        "ecr:InitiateLayerUpload",
        "ecr:UploadLayerPart",
        "ecr:CompleteLayerUpload"
      ],
      "Resource": "arn:aws:ecr:${AWS_REGION}:${ACCOUNT_ID}:repository/${APP_NAME}"
    },
    {
      "Sid": "ECSServiceAndTaskDef",
      "Effect": "Allow",
      "Action": [
        "ecs:UpdateService",
        "ecs:DescribeServices",
        "ecs:DescribeTaskDefinition",
        "ecs:RegisterTaskDefinition"
      ],
      "Resource": "*"
    },
    {
      "Sid": "IAMPassRoleToECS",
      "Effect": "Allow",
      "Action": ["iam:PassRole"],
      "Resource": [
        "arn:aws:iam::${ACCOUNT_ID}:role/${APP_NAME}-execution-role",
        "arn:aws:iam::${ACCOUNT_ID}:role/${APP_NAME}-task-role"
      ]
    }
  ]
}
EOF_PERM

aws iam put-role-policy \
  --role-name "${ECR_ROLE_NAME}" \
  --policy-name "${ROLE_PREFIX}ECRDeployPolicy" \
  --policy-document "file://${TMP_ECR_POLICY}"
rm -f "${TMP_ECR_POLICY}"

aws iam attach-role-policy \
  --role-name "${TF_ROLE_NAME}" \
  --policy-arn "arn:aws:iam::aws:policy/AdministratorAccess"

echo "================================================================"
echo "[+] SUCCESS! OIDC Roles Configured:"
echo "    AWS_DEPLOY_ROLE_ARN:    arn:aws:iam::${ACCOUNT_ID}:role/${ECR_ROLE_NAME}"
echo "    AWS_TF_DEPLOY_ROLE_ARN: arn:aws:iam::${ACCOUNT_ID}:role/${TF_ROLE_NAME}"
echo "================================================================"
