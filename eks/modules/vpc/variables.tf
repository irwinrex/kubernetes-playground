variable "name" {
  description = "VPC name"
  type        = string
}

variable "cidr" {
  description = "VPC CIDR"
  type        = string
  default     = "10.0.0.0/16"
}

variable "azs" {
  description = "Availability zones"
  type        = list(string)
}

variable "flow_log_retention_days" {
  description = "CloudWatch log retention days"
  type        = number
  default     = 90
}

variable "cluster_name" {
  description = "EKS cluster name for tagging"
  type        = string
}

variable "tags" {
  description = "Tags"
  type        = map(string)
  default     = {}
}

variable "node_role_arn" {
  description = "EKS node role ARN"
  type        = string
  default     = ""
}

variable "pod_role_arns" {
  description = "List of Pod IAM role ARNs for VPC Endpoint access"
  type        = list(string)
  default     = []
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "create_flow_log_group" {
  description = "Whether to create the CloudWatch log group for VPC Flow Logs. Set to false if it already exists."
  type        = bool
  default     = true
}

variable "create_flow_log_iam_role" {
  description = "Whether to create the IAM role for VPC Flow Logs. Set to false if it already exists."
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "Should be true if you want to provision a single shared NAT Gateway across all of your private networks"
  type        = bool
  default     = false
}

variable "enable_ipv6" {
  description = "Enable IPv6 for VPC and subnets"
  type        = bool
  default     = false
}

variable "private_subnet_ipv6_prefixes" {
  description = "IPv6 prefixes for private subnets"
  type        = list(string)
  default    = ["64", "65", "66"]
}

variable "public_subnet_ipv6_prefixes" {
  description = "IPv6 prefixes for public subnets"
  type        = list(string)
  default    = ["64", "65", "66"]
}

variable "private_subnet_assign_ipv6_address_on_creation" {
  description = "Specify true to indicate that network interfaces created in the private subnets should be assigned an IPv6 address"
  type        = bool
  default     = false
}

variable "public_subnet_assign_ipv6_address_on_creation" {
  description = "Specify true to indicate that network interfaces created in the public subnets should be assigned an IPv6 address"
  type        = bool
  default     = false
}

variable "eks_description" {
  description = "Hipaa compliance description"
  type        = bool
  default     = true
}
