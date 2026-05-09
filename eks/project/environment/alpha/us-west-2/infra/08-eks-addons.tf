resource "aws_eks_addon" "pod_identity" {
  cluster_name = "${local.prefix_name}-eks"
  addon_name    = "eks-pod-identity-agent"
  addon_version = data.aws_eks_addon_version.pod_identity.version

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [module.cilium]
}

resource "aws_eks_addon" "coredns" {
  cluster_name = "${local.prefix_name}-eks"
  addon_name    = "coredns"
  addon_version = data.aws_eks_addon_version.coredns.version

  configuration_values = jsonencode({
    nodeSelector = {
      "node-type" = "node-group"
    }
    tolerations = [
      {
        key      = "node-type"
        operator = "Equal"
        value    = "node-group"
        effect   = "NoSchedule"
      },
      {
        key      = "node-type"
        operator = "Equal"
        value    = "kptr-ondemand"
        effect   = "NoSchedule"
      },
      {
        key      = "node-type"
        operator = "Equal"
        value    = "kptr-mixed"
        effect   = "NoSchedule"
      },
      {
        key      = "node.cilium.io/agent-not-ready"
        operator = "Exists"
        effect   = "NoExecute"
      }
    ],
    resources = {
      requests = {
        cpu    = "100m"
        memory = "70Mi"
      }
      limits = {
        cpu    = "500m"
        memory = "170Mi"
      }
    }
  })

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [module.cilium]
}

resource "aws_eks_addon" "ebs_csi" {
  cluster_name = "${local.prefix_name}-eks"
  addon_name    = "aws-ebs-csi-driver"
  addon_version = data.aws_eks_addon_version.ebs_csi.version

  configuration_values = jsonencode({
    controller = {
      nodeSelector = {
        "node-type" = "node-group"
      }
      tolerations = [
        {
          key      = "node-type"
          operator = "Equal"
          value    = "node-group"
          effect   = "NoSchedule"
        },
        {
          key      = "node-type"
          operator = "Equal"
          value    = "kptr-ondemand"
          effect   = "NoSchedule"
        },
        {
          key      = "node-type"
          operator = "Equal"
          value    = "kptr-mixed"
          effect   = "NoSchedule"
        },
        {
          key      = "node.cilium.io/agent-not-ready"
          operator = "Exists"
          effect   = "NoExecute"
        }
      ]
      resources = {
        requests = {
          cpu    = "100m"
          memory = "128Mi"
        }
        limits = {
          cpu    = "500m"
          memory = "256Mi"
        }
      }
    }
    node = {
      tolerations = [
        {
          operator = "Exists"
        }
      ]
      resources = {
        requests = {
          cpu    = "50m"
          memory = "64Mi"
        }
        limits = {
          cpu    = "200m"
          memory = "128Mi"
        }
      }
    }
  })

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [module.cilium]
}

resource "aws_eks_pod_identity_association" "cilium" {
  cluster_name = "${local.prefix_name}-eks"
  namespace       = "kube-system"
  service_account = "cilium"
  role_arn        = module.iam.cni_role_arn
}

resource "aws_eks_pod_identity_association" "cilium_operator" {
  cluster_name = "${local.prefix_name}-eks"
  namespace       = "kube-system"
  service_account = "cilium-operator"
  role_arn        = module.iam.cni_role_arn
}

resource "aws_eks_pod_identity_association" "hubble_relay" {
  cluster_name = "${local.prefix_name}-eks"
  namespace       = "kube-system"
  service_account = "hubble-relay"
  role_arn        = module.iam.cni_role_arn
}

resource "aws_eks_pod_identity_association" "cilium_envoy" {
  cluster_name = "${local.prefix_name}-eks"
  namespace       = "kube-system"
  service_account = "cilium-envoy"
  role_arn        = module.iam.cni_role_arn
}

resource "aws_eks_pod_identity_association" "ebs_csi" {
  cluster_name = "${local.prefix_name}-eks"
  namespace       = "kube-system"
  service_account = "ebs-csi-controller-sa"
  role_arn        = module.iam.ebs_csi_role_arn
}

resource "aws_eks_pod_identity_association" "ebs_csi_node" {
  cluster_name = "${local.prefix_name}-eks"
  namespace       = "kube-system"
  service_account = "ebs-csi-node-sa"
  role_arn        = module.iam.ebs_csi_role_arn
}

resource "aws_eks_pod_identity_association" "project_app" {
  cluster_name = "${local.prefix_name}-eks"
  namespace       = "project"
  service_account = "project-app-sa"
  role_arn        = module.iam.pod_role_arn
}


