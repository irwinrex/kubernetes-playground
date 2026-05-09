module "lb_controller" {
  source = "../../../../../modules/lb_controller"

  cluster_name = data.terraform_remote_state.infra.outputs.cluster_name
  vpc_id       = data.terraform_remote_state.infra.outputs.vpc_id
  tags         = local.common_tags

  depends_on = [kubectl_manifest.gateway_api_crds_standard]
}