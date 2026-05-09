variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "account_id" {
  description = "AWS account ID"
  type        = string
}

variable "kms_key_arn" {
  description = "KMS key ARN for secrets and EBS encryption"
  type        = string
}

variable "tags" {
  description = "Tags"
  type        = map(string)
  default     = {}
}