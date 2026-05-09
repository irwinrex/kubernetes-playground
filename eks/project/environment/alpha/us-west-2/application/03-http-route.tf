resource "kubectl_manifest" "http_route" {
  for_each = { for route in local.http_routes : route.path_prefix => route }

  yaml_body = templatefile("${path.module}/manifests/http-route.yaml.tftpl", {
    http_routes = [each.value]
  })
}
