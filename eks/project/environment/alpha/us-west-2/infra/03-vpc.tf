module "vpc" {
  source = "../../../../../modules/vpc"

  name         = "${local.prefix_name}-vpc"
  cluster_name = "${local.prefix_name}-eks"
  cidr         = var.vpc_cidr
  azs          = length(var.azs) > 0 ? var.azs : slice(data.aws_availability_zones.available.names, 0, 3)
  aws_region   = var.aws_region

  flow_log_retention_days  = var.flow_log_retention_days
  create_flow_log_group    = true
  create_flow_log_iam_role = true

  enable_ipv6                  = var.enable_ipv6
  private_subnet_ipv6_prefixes = var.private_subnet_ipv6_prefixes
  public_subnet_ipv6_prefixes  = var.public_subnet_ipv6_prefixes

  private_subnet_assign_ipv6_address_on_creation = true
  public_subnet_assign_ipv6_address_on_creation  = true

  single_nat_gateway = true

  # Pre-construct ARNs to avoid circular dependency VPC -> EKS -> IAM -> VPC
  pod_role_arns = [
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${local.prefix_name}-eks-cni*",
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${local.prefix_name}-eks-ebs-csi*",
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${local.prefix_name}-eks-pod-role*",
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${local.prefix_name}-eks-node*",
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${local.prefix_name}-kptr*",
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${local.prefix_name}-eks-lb-controller*",
  ]

  tags = local.common_tags
}

