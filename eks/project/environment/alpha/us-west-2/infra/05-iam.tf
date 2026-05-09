module "iam" {
  source = "../../../../../modules/iam"

  cluster_name = "${local.prefix_name}-eks"
  account_id   = data.aws_caller_identity.current.account_id
  kms_key_arn  = module.eks.kms_key_arn
  tags         = local.common_tags
}
