output "vpc_id" {
  value = module.vpc.vpc_id
}

output "vpc_cidr" {
  value = module.vpc.vpc_cidr_block
}

output "vpc_ipv6_cidr_block" {
  value = module.vpc.vpc_ipv6_cidr_block
}

output "private_subnet_ids" {
  value = module.vpc.private_subnets
}

output "private_subnets_ipv6_cidr_blocks" {
  value = module.vpc.private_subnets_ipv6_cidr_blocks
}

output "public_subnet_ids" {
  value = module.vpc.public_subnets
}

output "public_subnets_ipv6_cidr_blocks" {
  value = module.vpc.public_subnets_ipv6_cidr_blocks
}

output "nat_gateway_ids" {
  value = module.vpc.nat_ids
}

output "nat_gateway_public_ips" {
  value = module.vpc.nat_public_ips
}

output "private_route_table_ids" {
  value = module.vpc.private_route_table_ids
}

output "public_route_table_ids" {
  value = module.vpc.public_route_table_ids
}

output "security_group_overlay_id" {
  value = aws_security_group.cilium_overlay.id
}
