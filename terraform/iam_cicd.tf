# ==============================================================================
# GitHub Actions CI/CD IAM Infrastructure (OIDC Federation & Split Roles)
# ==============================================================================
# Deliberately separates:
# - ${var.role_prefix}ECRDeployRole (scoped to ECR push + ECS task/service rollout)
# - ${var.role_prefix}TFDeployRole  (scoped to Terraform infrastructure applies)
# Zero static AWS access keys are created or stored in GitHub.
# ==============================================================================

data "aws_caller_identity" "current" {}

locals {
  github_repo_owner = split("/", var.github_repo)[0]
  github_repo_name  = split("/", var.github_repo)[1]

  github_oidc_sub_patterns = [
    "repo:${var.github_repo}:*",
    "repo:${local.github_repo_owner}*${local.github_repo_name}*:*"
  ]

  github_oidc_provider_arn = var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.github[0].arn
}

# ------------------------------------------------------------------------------
# 1. GitHub Actions OpenID Connect (OIDC) Provider (Create or Reuse Existing)
# ------------------------------------------------------------------------------
resource "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 1 : 0

  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
  thumbprint_list = [
    "6938fd4d98bab03faadb97b34396831e3780aea1",
    "1c58a3a8518e8759bf075b76b750d4f8d264fcd9"
  ]

  tags = {
    Name = "github-actions-oidc"
  }
}

data "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 0 : 1
  url   = "https://token.actions.githubusercontent.com"
}

# ------------------------------------------------------------------------------
# 2. Application Deployment Role (Least-Privilege ECR Push & ECS Rollout)
# ------------------------------------------------------------------------------
resource "aws_iam_role" "github_ecr_deploy" {
  name        = "${var.role_prefix}ECRDeployRole"
  description = "Scoped GitHub Actions OIDC role for container builds, ECR push, and ECS rolling updates"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = local.github_oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          }
          StringLike = {
            "token.actions.githubusercontent.com:sub" = local.github_oidc_sub_patterns
          }
        }
      }
    ]
  })

  tags = {
    Name    = "${var.role_prefix}ECRDeployRole"
    Purpose = "Application CD Pipeline"
  }
}

resource "aws_iam_role_policy" "github_ecr_deploy" {
  name = "${var.role_prefix}ECRDeployPolicy"
  role = aws_iam_role.github_ecr_deploy.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ECRAuthToken"
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Sid    = "ECRPushPull"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:PutImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload"
        ]
        Resource = aws_ecr_repository.app.arn
      },
      {
        Sid    = "ECSServiceAndTaskDef"
        Effect = "Allow"
        Action = [
          "ecs:UpdateService",
          "ecs:DescribeServices",
          "ecs:DescribeTaskDefinition",
          "ecs:RegisterTaskDefinition"
        ]
        Resource = "*"
      },
      {
        Sid    = "IAMPassRoleToECS"
        Effect = "Allow"
        Action = ["iam:PassRole"]
        Resource = [
          aws_iam_role.ecs_execution_role.arn,
          aws_iam_role.ecs_task_role.arn
        ]
      }
    ]
  })
}

# ------------------------------------------------------------------------------
# 3. Infrastructure Deployment Role (Terraform Plan & Apply)
# ------------------------------------------------------------------------------
resource "aws_iam_role" "github_tf_deploy" {
  name        = "${var.role_prefix}TFDeployRole"
  description = "Scoped GitHub Actions OIDC role for Terraform infrastructure deployments"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = local.github_oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          }
          StringLike = {
            "token.actions.githubusercontent.com:sub" = local.github_oidc_sub_patterns
          }
        }
      }
    ]
  })

  tags = {
    Name    = "${var.role_prefix}TFDeployRole"
    Purpose = "Infrastructure CI/CD Pipeline"
  }
}

resource "aws_iam_role_policy_attachment" "github_tf_deploy" {
  role       = aws_iam_role.github_tf_deploy.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}
