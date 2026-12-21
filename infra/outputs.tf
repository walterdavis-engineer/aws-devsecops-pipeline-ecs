output "app_url" {
  description = "Public URL of the service (through the ALB + WAF)."
  value       = "http://${aws_lb.main.dns_name}"
}

output "ecr_repository_url" {
  description = "Push images here."
  value       = aws_ecr_repository.app.repository_url
}

output "github_actions_role_arn" {
  description = "Set as the AWS_DEPLOY_ROLE_ARN GitHub Actions secret."
  value       = aws_iam_role.github_actions.arn
}

output "ecs_cluster_name" {
  description = "Set as the ECS_CLUSTER GitHub Actions variable."
  value       = aws_ecs_cluster.main.name
}

output "ecs_service_name" {
  description = "Set as the ECS_SERVICE GitHub Actions variable."
  value       = aws_ecs_service.app.name
}

output "ecs_task_family" {
  description = "Set as the ECS_TASK_FAMILY GitHub Actions variable."
  value       = aws_ecs_task_definition.app.family
}
