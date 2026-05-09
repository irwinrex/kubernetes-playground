resource "kubernetes_namespace" "project" {
  metadata {
    name = local.project_namespace
    labels = merge(local.common_tags, {
      "name" = local.project_namespace
    })
  }
}

resource "kubectl_manifest" "project_network_policy" {
  yaml_body = file("${path.module}/manifests/project-network-policy.yaml")

  depends_on = [kubernetes_namespace.project]
}
