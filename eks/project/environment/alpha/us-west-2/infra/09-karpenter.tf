module "karpenter" {
  source  = "../../../../../modules/karpenter"

  cluster_name      = "${local.prefix_name}-eks"
  cluster_endpoint  = module.eks.cluster_endpoint
  karpenter_version = var.karpenter_version
  resource_prefix   = "${local.prefix_name}-kptr"

  enable_spot_termination       = true
  iam_policy_use_name_prefix    = true
  iam_role_use_name_prefix      = true
  node_iam_role_use_name_prefix = true
  rule_name_prefix              = "${local.prefix_name}-kptr"
  service_account               = "karpenter"

  node_iam_role_additional_policies = {
    AmazonSSMManagedInstanceCore      = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
    AmazonEKSWorkerNodePolicy          = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
    AmazonEC2ContainerRegistryPullOnly = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly"
  }

  tags = local.common_tags
}

resource "kubectl_manifest" "karpenter_node_class" {
  yaml_body = yamlencode({
    apiVersion = "karpenter.k8s.aws/v1"
    kind       = "EC2NodeClass"
    metadata = {
      name = "${local.prefix_name}-ec2nodeclass"
      labels = merge(local.common_tags, {
        "karpenter.sh/discovery" = "${local.prefix_name}-eks"
      })
    }
    spec = {
      amiFamily = "Bottlerocket"
      role      = module.karpenter.node_iam_role_name
      subnetSelectorTerms = [
        {
          tags = {
            "karpenter.sh/discovery" = "${local.prefix_name}-eks"
          }
        }
      ]
      securityGroupSelectorTerms = [
        {
          tags = {
            "karpenter.sh/discovery" = "${local.prefix_name}-eks"
          }
        }
      ]
      amiSelectorTerms = [
        {
          alias = "bottlerocket@v1.59.0"
        }
      ]
      metadataOptions = {
        httpEndpoint            = "enabled"
        httpProtocolIPv6        = "disabled"
        httpPutResponseHopLimit = 2
        httpTokens              = "required"
      }
      blockDeviceMappings = [
        {
          deviceName = "/dev/xvda"
          ebs = {
            volumeSize = "10Gi"
            volumeType = "gp3"
            encrypted  = true
          }
        },
        {
          deviceName = "/dev/xvdb"
          ebs = {
            volumeSize = "20Gi"
            volumeType = "gp3"
            encrypted  = true
          }
        }
      ]
      tags = merge(local.common_tags, {
        Name = "${local.prefix_name}-kptr-nodes"
      })
    }
  })
}

resource "kubectl_manifest" "karpenter_node_pool_on_demand" {
  yaml_body = yamlencode({
    apiVersion = "karpenter.sh/v1"
    kind       = "NodePool"
    metadata = {
      name = "${local.prefix_name}-on-demand"
    }
    spec = {
      template = {
        metadata = {
          labels = {
            "node-type" = "kptr-ondemand"
          }
        }
        spec = {
          nodeClassRef = {
            group = "karpenter.k8s.aws"
            kind  = "EC2NodeClass"
            name  = "${local.prefix_name}-ec2nodeclass"
          }
          nodeNamePrefix = "${local.prefix_name}-kptr-ondemand"
          requirements = [
            {
              key      = "karpenter.sh/capacity-type"
              operator = "In"
              values   = ["on-demand"]
            },
            {
              key      = "karpenter.k8s.aws/instance-category"
              operator = "In"
              values   = ["c", "m", "t"]
            },
            {
              key      = "karpenter.k8s.aws/instance-cpu"
              operator = "In"
              values   = ["2", "4"]
            }
          ]
          taints = [
            {
              key    = "node-type"
              value  = "kptr-ondemand"
              effect = "NoSchedule"
            },
            {
              key    = "node.cilium.io/agent-not-ready"
              value  = "true"
              effect = "NoExecute"
            }
          ]
        }
      }
      limits = {
        cpu = "20"
      }
      disruption = {
        consolidationPolicy = "WhenEmptyOrUnderutilized"
        consolidateAfter    = "60s"
        expireAfter         = "720h"
      }
    }
  })

  depends_on = [kubectl_manifest.karpenter_node_class]
}

resource "kubectl_manifest" "karpenter_node_pool_mixed" {
  yaml_body = yamlencode({
    apiVersion = "karpenter.sh/v1"
    kind       = "NodePool"
    metadata = {
      name = "${local.prefix_name}-mixed"
    }
    spec = {
      template = {
        metadata = {
          labels = {
            "node-type" = "kptr-mixed"
          }
        }
        spec = {
          nodeClassRef = {
            group = "karpenter.k8s.aws"
            kind  = "EC2NodeClass"
            name  = "${local.prefix_name}-ec2nodeclass"
          }
          nodeNamePrefix = "${local.prefix_name}-kptr-mixed"
          requirements = [
            {
              key      = "karpenter.sh/capacity-type"
              operator = "In"
              values   = ["spot", "on-demand"]
            },
            {
              key      = "karpenter.k8s.aws/instance-category"
              operator = "In"
              values   = ["t", "c", "m"]
            },
            {
              key      = "karpenter.k8s.aws/instance-cpu"
              operator = "In"
              values   = ["2", "4"]
            }
          ]
          taints = [
            {
              key    = "node-type"
              value  = "kptr-mixed"
              effect = "NoSchedule"
            },
            {
              key    = "node.cilium.io/agent-not-ready"
              value  = "true"
              effect = "NoExecute"
            }
          ]
        }
      }
      limits = {
        cpu = "100"
      }
      disruption = {
        consolidationPolicy = "WhenEmptyOrUnderutilized"
        consolidateAfter    = "60s"
        expireAfter         = "720h"
      }
    }
  })

  depends_on = [kubectl_manifest.karpenter_node_class]
}
