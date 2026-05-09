resource "kubectl_manifest" "cilium_cluster_wide_policy" {
  yaml_body = templatefile("${path.module}/manifests/cilium-cluster-wide-policy.yaml", {
    vpc_cidr      = data.terraform_remote_state.infra.outputs.vpc_cidr
    vpc_ipv6_cidr = data.terraform_remote_state.infra.outputs.vpc_ipv6_cidr
  })
}
