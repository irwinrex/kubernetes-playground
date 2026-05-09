resource "kubectl_manifest" "aws_nlb_gateway" {
  yaml_body = templatefile("${path.module}/manifests/nlb-gateway.yaml", {
    lb_name           = "${local.prefix_name}-nlb"
    acm_arn           = local.acm_arn
    security_group_id = aws_security_group.nlb.id
  })

  depends_on = [
    kubectl_manifest.gateway_api_crds_standard,
    kubectl_manifest.gateway_classes["aws-nlb"]
  ]
}