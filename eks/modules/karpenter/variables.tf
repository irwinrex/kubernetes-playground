variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "cluster_endpoint" {
  description = "EKS cluster endpoint"
  type        = string
}

variable "karpenter_version" {
  description = "Karpenter Helm chart version"
  type        = string
  default     = "1.3.4"
}

variable "tags" {
  description = "Tags"
  type        = map(string)
  default     = {}
}

variable "namespace" {
  description = "The namespace where Karpenter will be installed"
  type        = string
  default     = "karpenter"
}

variable "resource_prefix" {
  description = "Prefix for all Karpenter resources"
  type        = string
}

variable "iam_role_additional_policies" {
  description = "Additional IAM policies to attach to the Karpenter controller role"
  type        = map(string)
  default     = {}
}

variable "node_iam_role_additional_policies" {
  description = "Additional IAM policies to attach to the Karpenter node role"
  type        = map(string)
  default     = {}
}

variable "enable_spot_termination" {
  description = "Determines whether to enable Spot termination handling"
  type        = bool
  default     = true
}

variable "iam_policy_use_name_prefix" {
  description = "Determines whether the IAM policy name uses a prefix"
  type        = bool
  default     = false
}

variable "iam_role_use_name_prefix" {
  description = "Determines whether the IAM role name uses a prefix"
  type        = bool
  default     = false
}

variable "node_iam_role_use_name_prefix" {
  description = "Determines whether the node IAM role name uses a prefix"
  type        = bool
  default     = false
}

variable "queue_name" {
  description = "Name of the SQS queue for interruption handling"
  type        = string
  default     = null
}

variable "rule_name_prefix" {
  description = "Prefix for the EventBridge rules"
  type        = string
  default     = "Karpenter"
}

variable "service_account" {
  description = "The name of the service account to use"
  type        = string
  default     = "karpenter"
}
