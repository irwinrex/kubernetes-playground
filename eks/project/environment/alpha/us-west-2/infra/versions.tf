terraform {
  required_version = ">= 1.14"

  required_providers {
    aws        = { source = "hashicorp/aws", version = ">= 6.42" }
    helm       = { source = "hashicorp/helm", version = "~> 3.1" }
    kubernetes = { source = "hashicorp/kubernetes", version = "~> 3.1" }
    kubectl    = { source = "gavinbunney/kubectl", version = ">= 1.19" }
    http       = { source = "hashicorp/http", version = ">= 3.4" }
  }
}
