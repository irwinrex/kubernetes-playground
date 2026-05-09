output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_arn" {
  value = module.eks.cluster_arn
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "cluster_certificate_data" {
  value = module.eks.cluster_certificate_authority_data
}

output "kms_key_arn" {
  value = aws_kms_key.secrets.arn
}

output "kms_key_id" {
  value = aws_kms_key.secrets.key_id
}

output "cluster_primary_security_group_id" {
  value = module.eks.cluster_primary_security_group_id
}

output "node_security_group_id" {
  value = module.eks.node_security_group_id
}

output "cluster_service_cidr" {
  value = module.eks.cluster_service_cidr
}

output "cluster_ip_family" {
  value = module.eks.cluster_ip_family
}