variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-west-2"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "alpha"
}

variable "project" {
  description = "Project name"
  type        = string
  default     = "project"
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}

variable "vpc_cidr" {
  description = "VPC CIDR"
  type        = string
  default     = "10.0.0.0/16"
}

variable "azs" {
  description = "Availability zones"
  type        = list(string)
  default     = []
}

variable "kubernetes_version" {
  description = "Kubernetes version"
  type        = string
  default     = "1.35"
}

variable "cilium_version" {
  description = "Cilium Helm chart version"
  type        = string
  default     = "1.19.1"
}

variable "enable_wireguard" {
  description = "Enable Cilium WireGuard pod traffic encryption"
  type        = bool
  default     = true
}

variable "enable_node_encryption" {
  description = "Enable Cilium WireGuard node-to-node encryption"
  type        = bool
  default     = true
}

variable "enable_arc_zonal_shift" {
  description = "Enable ARC zonal shift support for the EKS cluster"
  type        = bool
  default     = true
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

variable "flow_log_retention_days" {
  description = "CloudWatch log retention days"
  type        = number
  default     = 7
}

variable "enable_ipv6" {
  description = "Enable IPv6 for VPC and subnets"
  type        = bool
  default     = true
}

variable "private_subnet_ipv6_prefixes" {
  description = "IPv6 prefixes for private subnets"
  type        = list(string)
  default     = ["0", "1", "2"]
}

variable "public_subnet_ipv6_prefixes" {
  description = "IPv6 prefixes for public subnets"
  type        = list(string)
  default     = ["10", "11", "12"]
}

variable "karpenter_version" {
  description = "Karpenter Helm chart version"
  type        = string
  default     = "1.12.0"
}
