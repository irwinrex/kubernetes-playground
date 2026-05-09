output "node_iam_role_name" {
  description = "The name of the IAM role for Karpenter nodes"
  value       = module.karpenter.node_iam_role_name
}

output "node_iam_role_arn" {
  description = "The ARN of the IAM role for Karpenter nodes"
  value       = module.karpenter.node_iam_role_arn
}

output "controller_iam_role_arn" {
  description = "The ARN of the IAM role for Karpenter controller"
  value       = module.karpenter.iam_role_arn
}

output "queue_name" {
  description = "The name of the SQS queue for Karpenter interruption handling"
  value       = module.karpenter.queue_name
}
