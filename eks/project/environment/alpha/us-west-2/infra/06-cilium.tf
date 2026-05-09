module "cilium" {
  source = "../../../../../modules/cilium"

  cluster_name           = "${local.prefix_name}-eks"
  cluster_endpoint       = module.eks.cluster_endpoint
  aws_region             = var.aws_region
  vpc_cidr               = module.vpc.vpc_cidr
  ipv6_vpc_cidr          = module.vpc.vpc_ipv6_cidr_block
  cni_role_arn           = module.iam.cni_role_arn
  cilium_version         = var.cilium_version
  values_template_path   = "${path.module}/manifests/cilium-values.yaml.tftpl"
  enable_wireguard       = var.enable_wireguard
  enable_node_encryption = var.enable_node_encryption

  depends_on = [
    module.eks,
    module.iam
  ]
}
