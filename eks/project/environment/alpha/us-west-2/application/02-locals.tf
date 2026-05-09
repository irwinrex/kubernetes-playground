locals {
  project     = "project"
  environment = "alpha"
  prefix_name = "${local.project}-${local.environment}"

  http_routes = [
    { path_prefix = "/test", service_name = "stress-test", namespace = "${local.project_namespace}", port = "${local.test_app_container_port}"}
  ]

  test_app_name      = "stress-test"
  test_app_container_port = 8000
  project_namespace   = "project"

  common_tags = {
    Project            = "project"
    Environment        = "alpha"
    ManagedBy          = "terraform"
    Terraform          = "true"
    DataClassification = "HIPAA-Protected"
    Owner              = "DevOps-Team"
    CostCenter         = "Product"
  }
}
