variable "aws_region" {
  description = "AWS region for all infrastructure resources"
  type        = string
  default     = "us-west-2"
}

variable "environment" {
  description = "Deployment environment name"
  type        = string
  default     = "prod"
}

variable "project_name" {
  description = "Project tag value applied across AWS resources"
  type        = string
  default     = "consulting-web"
}

variable "app_name" {
  description = "Application and AWS resource naming prefix"
  type        = string
  default     = "consulting-web"
}

variable "role_prefix" {
  description = "IAM role name prefix for GitHub Actions OIDC deploy roles"
  type        = string
  default     = "ConsultingWeb"
}

variable "vpc_cidr" {
  description = "CIDR block for the dedicated VPC"
  type        = string
  default     = "10.20.0.0/16"
}

variable "container_port" {
  description = "Non-root port exposed by the nginx reverse-proxy container"
  type        = number
  default     = 8080
}

variable "app_count" {
  description = "Number of Fargate task replicas across Availability Zones"
  type        = number
  default     = 2
}

variable "fargate_cpu" {
  description = "Fargate CPU units (256 = 0.25 vCPU)"
  type        = number
  default     = 256
}

variable "fargate_memory" {
  description = "Fargate memory in MiB (512 = 512 MiB RAM)"
  type        = number
  default     = 512
}

variable "domain_name" {
  description = "Custom apex domain managed in Route 53 (required; supply via terraform.tfvars or TF_VAR_domain_name)"
  type        = string
}

variable "github_repo" {
  description = "GitHub repository formatted as owner/repo for OIDC trust policy (required; supply via terraform.tfvars or TF_VAR_github_repo)"
  type        = string
}

variable "contact_to_email" {
  description = "Destination address for contact form forwarding (defaults to info@<domain_name> when empty)"
  type        = string
  default     = ""
}

variable "contact_from_email" {
  description = "Verified SES sender address for contact form forwarding (defaults to noreply@<domain_name> when empty)"
  type        = string
  default     = ""
}

variable "email_transport" {
  description = "Backend contact email transport mode: 'ses' (AWS SESv2 via IAM task role) or 'log' (structured logs)"
  type        = string
  default     = "ses"

  validation {
    condition     = contains(["ses", "log"], var.email_transport)
    error_message = "email_transport must be either 'ses' or 'log'."
  }
}

variable "enable_ses_sending" {
  description = "Attach least-privilege Amazon SES SendEmail permission to the ECS task role"
  type        = bool
  default     = true
}

variable "create_oidc_provider" {
  description = "Set true for greenfield AWS accounts without an existing GitHub Actions OIDC provider; false looks up the existing provider"
  type        = bool
  default     = false
}

variable "site_verification_txt" {
  description = "Optional apex TXT verification record (e.g., Google Workspace / domain verification) supplied via .env or TF_VAR_site_verification_txt"
  type        = string
  default     = ""
}

variable "apex_txt_records" {
  description = "Optional additional apex TXT records (e.g., SPF) merged with site_verification_txt into the single Route 53 apex TXT RRSet"
  type        = list(string)
  default     = []
}

variable "mx_record" {
  description = "Optional single apex MX record in Route 53 '<priority> <host>' format (e.g., '1 SMTP.GOOGLE.COM') supplied via .env or TF_VAR_mx_record"
  type        = string
  default     = ""
}

variable "mx_records" {
  description = "Optional list of additional apex MX records merged with mx_record into the Route 53 apex MX RRSet"
  type        = list(string)
  default     = []
}

variable "spf_record" {
  description = "Optional apex SPF TXT record (e.g., 'v=spf1 include:_spf.google.com include:amazonses.com ~all'). When empty and enable_ses_sending is true, defaults to 'v=spf1 include:amazonses.com ~all'."
  type        = string
  default     = ""
}

variable "dmarc_policy" {
  description = "DMARC policy for _dmarc.<domain> ('none', 'quarantine', or 'reject')"
  type        = string
  default     = "none"

  validation {
    condition     = contains(["none", "quarantine", "reject"], var.dmarc_policy)
    error_message = "dmarc_policy must be 'none', 'quarantine', or 'reject'."
  }
}
