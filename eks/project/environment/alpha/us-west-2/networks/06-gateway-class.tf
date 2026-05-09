resource "kubectl_manifest" "gateway_classes" {
  for_each = { for doc in [for d in split("---", file("${path.module}/manifests/gateway-class.yaml")) : yamldecode(d) if d != ""] : doc.metadata.name => doc }
  yaml_body = yamlencode(each.value)

  depends_on = [
    kubectl_manifest.gateway_api_crds_standard
  ]
}