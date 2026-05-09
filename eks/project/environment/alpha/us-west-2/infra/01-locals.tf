locals {
  prefix_name = "${var.project}-${var.environment}"

  common_tags = merge(
    var.tags,
    {
      Project            = var.project
      Environment        = var.environment
      ManagedBy          = "terraform"
      Terraform          = "true"
      DataClassification = "HIPAA-Protected"
      Owner              = "DevOps-Team"
      CostCenter         = "Product"
    }
  )

  admin_users = try(jsondecode(data.aws_s3_object.admin_users.body).admin_users, [])
  allowed_ips = try(jsondecode(data.aws_s3_object.allowed_ips.body).allowed_ips, [])

}
