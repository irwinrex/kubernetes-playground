output "cni_role_arn" {
  value = aws_iam_role.cni_role.arn
}

output "ebs_csi_role_arn" {
  value = aws_iam_role.ebs_csi_role.arn
}

output "pod_role_arn" {
  value = aws_iam_role.pod_role.arn
}




