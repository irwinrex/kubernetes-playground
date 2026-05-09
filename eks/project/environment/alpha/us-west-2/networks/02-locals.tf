locals {
  project     = "project"
  environment = "alpha"
  prefix_name = "${local.project}-${local.environment}"
  project_namespace = "project"

  common_tags = {
    Project            = "project"
    Environment        = "alpha"
    ManagedBy          = "terraform"
    Terraform          = "true"
    DataClassification = "HIPAA-Protected"
    Owner              = "DevOps-Team"
    CostCenter         = "Product"
  }

  acm_arn = try(jsondecode(data.aws_s3_object.acm_arn.body).acm_arn, "")
}
