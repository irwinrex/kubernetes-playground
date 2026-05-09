terraform {
  backend "s3" {
    bucket       = "project-bucket-data"
    key          = "eks/project/environment/alpha/us-west-2/infra/terraform.tfstate"
    region       = "us-west-2"
    encrypt      = true
    use_lockfile = true
  }
}
