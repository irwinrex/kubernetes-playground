
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.18.0"

  name               = var.cluster_name
  kubernetes_version = var.kubernetes_version

  vpc_id     = var.vpc_id
  subnet_ids = var.subnet_ids

  ip_family                  = var.ip_family
  create_cni_ipv6_iam_policy = var.create_cni_ipv6_iam_policy

  zonal_shift_config = var.zonal_shift_config

  # Modern Authentication & Access
  authentication_mode                      = "API"
  enable_cluster_creator_admin_permissions = false

  access_entries = {
    for user in var.admin_users : user => {
      principal_arn = user
      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }

  # Encryption
  create_kms_key = false
  encryption_config = {
    provider_key_arn = aws_kms_key.secrets.arn
    resources        = ["secrets"]
  }

  endpoint_public_access       = var.endpoint_public_access
  endpoint_public_access_cidrs = var.public_access_cidrs
  endpoint_private_access      = true
enable_irsa = false

  security_group_tags = merge(var.tags, {
    "karpenter.sh/discovery" = var.cluster_name
  })

  node_security_group_tags = merge(var.tags, {
    "karpenter.sh/discovery" = var.cluster_name
  })

  enabled_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]
  cloudwatch_log_group_retention_in_days = var.cloudwatch_log_group_retention_in_days

  putin_khuylo = var.eks_description

  tags = var.tags
}
