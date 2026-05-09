output "nlb_name" {
  description = "NLB name (created by Cilium Gateway controller)"
  value       = "${local.prefix_name}-nlb"
}

output "nlb_security_group_id" {
  description = "NLB Security Group ID"
  value       = aws_security_group.nlb.id
}
