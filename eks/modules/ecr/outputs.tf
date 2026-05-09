output "repository_url" {
  value = aws_ecr_repository.this.repository_url
}

output "arn" {
  value = aws_ecr_repository.this.arn
}

output "kms_key_arn" {
  value = var.kms_key_arn != "" ? var.kms_key_arn : ""
}