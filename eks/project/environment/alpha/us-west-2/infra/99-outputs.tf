output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "cluster_arn" {
  value = module.eks.cluster_arn
}

output "kubernetes_version" {
  value = var.kubernetes_version
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "vpc_cidr" {
  value = module.vpc.vpc_cidr
}

output "vpc_ipv6_cidr" {
  value = module.vpc.vpc_ipv6_cidr_block
}

output "private_subnet_ids" {
  value = module.vpc.private_subnet_ids
}

output "private_subnet_ipv6_prefixes" {
  value = module.vpc.private_subnets_ipv6_cidr_blocks
}

output "public_subnet_ids" {
  value = module.vpc.public_subnet_ids
}

output "public_subnet_ipv6_prefixes" {
  value = module.vpc.public_subnets_ipv6_cidr_blocks
}

output "nat_gateway_ids" {
  value = module.vpc.nat_gateway_ids
}

output "nat_gateway_public_ips" {
  value = module.vpc.nat_gateway_public_ips
}

output "security_group_overlay_id" {
  value = module.vpc.security_group_overlay_id
}

output "cluster_certificate_data" {
  value = module.eks.cluster_certificate_data
}

output "node_iam_role_arn" {
  value = module.eks_node_group.iam_role_arn
}

output "cni_role_arn" {
  value = module.iam.cni_role_arn
}

output "ebs_csi_role_arn" {
  value = module.iam.ebs_csi_role_arn
}

output "pod_role_arn" {
  value = module.iam.pod_role_arn
}

output "cluster_ip_family" {
  value = module.eks.cluster_ip_family
}

output "cilium_release_name" {
  value = module.cilium.release_name
}

output "cilium_release_namespace" {
  value = module.cilium.release_namespace
}

output "cilium_release_version" {
  value = module.cilium.release_version
}

output "coredns_addon_version" {
  value = aws_eks_addon.coredns.addon_version
}

output "ebs_csi_addon_version" {
  value = aws_eks_addon.ebs_csi.addon_version
}

output "arc_zonal_shift_enabled" {
  value = var.enable_arc_zonal_shift
}

output "system_node_desired_size" {
  value = var.system_node_desired_size
}

output "kms_key_arn" {
  value = module.eks.kms_key_arn
}
