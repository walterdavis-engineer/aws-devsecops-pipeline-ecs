variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name prefix used for all resources."
  type        = string
  default     = "copious-devsecops-demo"
}

variable "github_repo" {
  description = "GitHub repo allowed to assume the deploy role, as 'owner/repo'."
  type        = string
}

variable "github_branch" {
  description = "Branch allowed to deploy via OIDC."
  type        = string
  default     = "main"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "container_port" {
  description = "Port the container listens on."
  type        = number
  default     = 8080
}

variable "desired_count" {
  description = "Number of Fargate tasks to run."
  type        = number
  default     = 1
}

variable "waf_rate_limit" {
  description = "Max requests per 5 minutes per IP before the WAF blocks it."
  type        = number
  default     = 1000
}

variable "create_oidc_provider" {
  description = "Create the account-wide GitHub OIDC provider. Set false if another stack in this account already manages it."
  type        = bool
  default     = true
}

variable "enable_security_services" {
  description = <<-EOT
    Enable account-level security monitoring (GuardDuty, Security Hub, CloudTrail).
    Low-cost but NOT free. Keep false while building; set true for the screenshots.
  EOT
  type        = bool
  default     = false
}
