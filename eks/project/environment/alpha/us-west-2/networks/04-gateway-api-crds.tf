resource "kubectl_manifest" "gateway_api_crds_standard" {
  for_each = data.kubectl_file_documents.gateway_api_crds_standard.manifests
  yaml_body = each.value

  wait = true
}

