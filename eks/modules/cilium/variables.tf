variable "release_name" {
  description = "Cilium Helm release name"
  type        = string
  default     = "cilium"
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "cluster_endpoint" {
  description = "EKS cluster API endpoint"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR used for native routing"
  type        = string
}

variable "ipv6_vpc_cidr" {
  description = "VPC IPv6 CIDR used for native routing"
  type        = string
  default     = null
}

variable "cni_role_arn" {
  description = "IAM role ARN used by the Cilium operator for AWS ENI IPAM"
  type        = string
}

variable "cilium_version" {
  description = "Cilium Helm chart version"
  type        = string
}

variable "values_template_path" {
  description = "Absolute path to the Cilium Helm values template"
  type        = string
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
