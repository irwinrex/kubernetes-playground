# EKS Cluster (Control Plane Only)
module "eks" {
  source = "../../../../../modules/eks"

  cluster_name                       = "${local.prefix_name}-eks"
  kubernetes_version                 = var.kubernetes_version
  vpc_id                             = module.vpc.vpc_id
  subnet_ids                         = module.vpc.private_subnet_ids
  node_additional_security_group_ids = [module.vpc.security_group_overlay_id]
  admin_users                        = local.admin_users
  endpoint_public_access             = true
  public_access_cidrs                = [for ip in local.allowed_ips : ip if can(cidrnetmask(ip))]
  ip_family                          = "ipv4"
  create_cni_ipv6_iam_policy         = false
  zonal_shift_config = {
    enabled = var.enable_arc_zonal_shift
  }

  tags = local.common_tags
}

resource "aws_ebs_encryption_by_default" "enabled" {
  enabled = true
}
