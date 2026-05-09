data "aws_s3_object" "admin_users" {
  bucket = "project-bucket-data-configs"
  key    = "project/eks/alpha/us-west-2/admin-users.json"
}

data "aws_s3_object" "allowed_ips" {
  bucket = "project-bucket-data-configs"
  key    = "project/eks/alpha/us-west-2/ip.json"
}

data "aws_caller_identity" "current" {}

data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_eks_addon_version" "coredns" {
  addon_name         = "coredns"
  kubernetes_version = var.kubernetes_version
  most_recent        = true
}

data "aws_eks_addon_version" "ebs_csi" {
  addon_name         = "aws-ebs-csi-driver"
  kubernetes_version = var.kubernetes_version
  most_recent        = true
}

data "aws_eks_addon_version" "pod_identity" {
  addon_name         = "eks-pod-identity-agent"
  kubernetes_version = var.kubernetes_version
  most_recent        = true
}
