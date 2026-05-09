data "aws_s3_object" "acm_arn" {
  bucket = "project-bucket-data-configs"
  key    = "project/eks/alpha/us-west-2/acm.json"
}

data "http" "gateway_api_crds_standard" {
  url = "https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.5.0/standard-install.yaml"
}





data "kubectl_file_documents" "gateway_api_crds_standard" {
  content = data.http.gateway_api_crds_standard.response_body
}



