output "custom_domain_url" {
  description = "Primary HTTPS URL for the deployed website"
  value       = "https://${var.domain_name}"
}

output "alb_dns_name" {
  description = "Public DNS hostname of the Application Load Balancer"
  value       = aws_lb.main.dns_name
}

output "ecr_repository_url" {
  description = "Amazon ECR Repository URL for container image push"
  value       = aws_ecr_repository.app.repository_url
}

output "ecs_cluster_name" {
  description = "Name of the ECS Fargate cluster"
  value       = aws_ecs_cluster.main.name
}

output "ecs_service_name" {
  description = "Name of the ECS Fargate service"
  value       = aws_ecs_service.main.name
}

output "contact_to_email" {
  description = "Configured destination email for contact form submissions"
  value       = local.effective_contact_to
}

output "contact_from_email" {
  description = "Configured SES sender email for contact form submissions"
  value       = local.effective_contact_from
}

output "acm_certificate_arn" {
  description = "ARN of the validated ACM wildcard SSL/TLS certificate"
  value       = aws_acm_certificate_validation.cert.certificate_arn
}

output "ses_domain_identity_arn" {
  description = "ARN of the verified Amazon SES domain identity (when enabled)"
  value       = var.enable_ses_sending ? aws_ses_domain_identity.main[0].arn : null
}

output "github_actions_oidc_provider_arn" {
  description = "ARN of the GitHub Actions OIDC identity provider"
  value       = local.github_oidc_provider_arn
}

output "github_actions_ecr_role_arn" {
  description = "ARN of the scoped GitHub Actions role for container ECR/ECS deployments"
  value       = aws_iam_role.github_ecr_deploy.arn
}

output "github_actions_tf_role_arn" {
  description = "ARN of the scoped GitHub Actions role for Terraform infrastructure deployments"
  value       = aws_iam_role.github_tf_deploy.arn
}
