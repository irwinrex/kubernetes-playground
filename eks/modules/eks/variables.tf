variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs"
  type        = list(string)
}

variable "node_additional_security_group_ids" {
  description = "List of additional security group IDs to attach to the nodes"
  type        = list(string)
  default     = []
}

variable "node_iam_role_arn" {
  description = "IAM role ARN of the EKS nodes"
  type        = string
  default     = null
}

variable "admin_users" {
  description = "List of IAM user ARNs to grant admin access to the cluster"
  type        = list(string)
  default     = []
}

variable "zonal_shift_config" {
  description = "ARC zonal shift configuration for the EKS cluster"
  type = object({
    enabled = optional(bool)
  })
  default = null
}

variable "system_node_instance_types" {
  description = "Instance types for the system managed node group"
  type        = list(string)
  default     = ["t4g.medium"]
}

variable "system_node_min_size" {
  description = "Minimum size for the system managed node group"
  type        = number
  default     = 2
}

variable "system_node_max_size" {
  description = "Maximum size for the system managed node group"
  type        = number
  default     = 2
}

variable "system_node_desired_size" {
  description = "Desired size for the system managed node group"
  type        = number
  default     = 2
}

variable "endpoint_public_access" {
  description = "Whether the EKS public API server endpoint is enabled"
  type        = bool
  default     = false
}

variable "public_access_cidrs" {
  description = "List of CIDR blocks which can access the EKS public API server endpoint"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "ip_family" {
  description = "The IP family used to assign Kubernetes pod and service addresses. Valid values are `ipv4` (default) and `ipv6`. You can only specify an IP family when you create a cluster, changing this value will force a new cluster to be created"
  type        = string
  default     = "ipv4"
}

variable "create_cni_ipv6_iam_policy" {
  description = "Whether to create the AmazonEKS_CNI_IPv6_Policy"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags"
  type        = map(string)
  default     = {}
}

variable "cloudwatch_log_group_retention_in_days" {
  description = "CloudWatch log retention"
  type        = number
  default     = 2557
}

variable "eks_description" {
  description = "Hipaa compliance description"
  type        = bool
  default     = true
}
