resource "helm_release" "this" {
  name             = var.release_name
  chart            = "cilium"
  version          = var.cilium_version
  namespace        = "kube-system"
  create_namespace = false
  repository       = "https://helm.cilium.io"

  atomic            = false
  cleanup_on_fail   = true
  dependency_update = true
  max_history       = 5
  timeout           = 300
  wait              = false

  values = [
    templatefile(var.values_template_path, {
      cluster_name           = var.cluster_name
      k8s_service_host       = replace(var.cluster_endpoint, "https://", "")
      aws_region             = var.aws_region
      vpc_cidr               = var.vpc_cidr
      ipv6_vpc_cidr          = var.ipv6_vpc_cidr
      cni_role_arn           = var.cni_role_arn
      enable_wireguard       = var.enable_wireguard
      enable_node_encryption = var.enable_node_encryption
    })
  ]
}
