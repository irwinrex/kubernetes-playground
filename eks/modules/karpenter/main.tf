module "karpenter" {
  source  = "terraform-aws-modules/eks/aws//modules/karpenter"
  version = "~> 21.20.0"

  cluster_name = var.cluster_name
  namespace    = var.namespace
  service_account = var.service_account

  iam_role_name      = "${var.resource_prefix}-karpenter"
  node_iam_role_name = "${var.resource_prefix}-karpenter-node"

  iam_policy_use_name_prefix      = var.iam_policy_use_name_prefix
  iam_role_use_name_prefix        = var.iam_role_use_name_prefix
  node_iam_role_use_name_prefix   = var.node_iam_role_use_name_prefix
  rule_name_prefix                = var.rule_name_prefix
  queue_name                      = var.queue_name

  enable_spot_termination = var.enable_spot_termination
  enable_inline_policy    = true

  # Enable Pod Identity
  create_pod_identity_association = true

  # Enable Access Entry so Karpenter nodes can join the cluster
  create_access_entry = true

  iam_role_policies = var.iam_role_additional_policies

  node_iam_role_attach_cni_policy = false

  # Attach additional IAM policies to the Karpenter node role
  node_iam_role_additional_policies = var.node_iam_role_additional_policies

  tags = var.tags
}

resource "kubernetes_namespace_v1" "karpenter" {
  metadata {
    name = var.namespace
  }
}

resource "helm_release" "karpenter" {
  namespace  = kubernetes_namespace_v1.karpenter.metadata[0].name
  name       = "karpenter"
  repository = "oci://public.ecr.aws/karpenter"
  chart      = "karpenter"
  version    = var.karpenter_version
  wait       = true

  depends_on = [kubernetes_namespace_v1.karpenter]

  values = [
    yamlencode({
      serviceAccount = {
        name = var.service_account
      }
      nodeSelector = {
        "node-type" = "node-group"
      }
      resources = {
        requests = {
          cpu    = "100m"
          memory = "200Mi"
        }
        limits = {
          cpu    = "500m"
          memory = "512Mi"
        }
      }
      tolerations = [
        {
          key      = "node-type"
          operator = "Equal"
          value    = "node-group"
          effect   = "NoSchedule"
        },
        {
          key      = "node.cilium.io/agent-not-ready"
          operator = "Exists"
          effect   = "NoExecute"
        }
      ]
      settings = {
        clusterName       = var.cluster_name
        clusterEndpoint   = var.cluster_endpoint
        interruptionQueue = module.karpenter.queue_name
      }
    })
  ]
}

