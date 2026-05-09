module "ecr" {
  source = "../../../../modules/ecr"

  name        = "${local.prefix_name}-${local.test_app_name}"
  kms_key_arn = data.terraform_remote_state.infra.outputs.kms_key_arn
  tags        = local.common_tags
}
