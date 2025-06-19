# ----------------------------------------------------------------------------
# DATA SOURCE: AWS Caller Identity
# ----------------------------------------------------------------------------
data "aws_caller_identity" "current" {}

# ----------------------------------------------------------------------------
# MODULE: EKS with Cilium Compatibility (Initial Bootstrapping Phase)
# ----------------------------------------------------------------------------
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "20.37.0"

  cluster_name    = "${local.env}-eks"
  cluster_version = local.eks_version

  vpc_id                   = module.vpc.vpc_id
  subnet_ids               = module.vpc.private_subnets
  control_plane_subnet_ids = module.vpc.private_subnets

  cluster_endpoint_public_access  = true
  cluster_endpoint_private_access = true

  bootstrap_self_managed_addons = true

  # The following cluster_addons are explicitly disabled or commented out
  # as they will be self-managed or replaced by Cilium.
  cluster_addons = {
    coredns                = { resolve_conflicts = "OVERWRITE" }
    vpc-cni                = { enabled = false }
    kube-proxy             = { enabled = false }
    eks-pod-identity-agent = { resolve_conflicts = "OVERWRITE" }
  }

  eks_managed_node_groups = {
    "${local.env}-${local.project}" = {
      ami_type       = "BOTTLEROCKET_x86_64"
      instance_types = ["t3a.medium"]

      min_size     = 1
      max_size     = 3
      desired_size = 1

      create_access_entry = true
      access_entry_metadata = {
        kubernetes_groups = ["system:masters"]
      }

      iam_role_additional_policies = {
        AmazonSSMManagedInstanceCore       = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
        AmazonEKSWorkerNodePolicy          = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
        AmazonEC2ContainerRegistryReadOnly = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
      }

      taints = {
        critical = {
          key    = "node.cilium.io/agent-not-ready"
          value  = "true"
          effect = "NO_EXECUTE"
        }
      }

      labels = {
        "karpenter.sh/discovery" = "${local.eks_name}-kpt"
        Environment              = local.env
        NodeType                 = "management"
      }
    }
  }

  authentication_mode                      = "API"
  enable_cluster_creator_admin_permissions = false

  access_entries = {
    TerraformRunnerAdmin = {
      principal_arn = data.aws_caller_identity.current.arn
      policy_associations = {
        ClusterAdmin = {
          policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = { type = "cluster" }
        }
      }
    }
  }

  node_security_group_tags = {
    "karpenter.sh/discovery" = "${local.env}-kpt"
  }
  cluster_tags = {
    "karpenter.sh/discovery" = "${local.env}-kpt"
  }

  tags = {
    Environment = local.env
    Terraform   = "true"
  }
}

# ----------------------------------------------------------------------------
# MODULE: IAM Role for Cilium IRSA (using EKS Pod Identity)
# ----------------------------------------------------------------------------
data "aws_iam_policy_document" "cilium_irsa" {
  statement {
    effect = "Allow"
    actions = [
      "ec2:AssignPrivateIpAddresses",
      "ec2:AttachNetworkInterface",
      "ec2:CreateNetworkInterface",
      "ec2:CreateTags",
      "ec2:DeleteNetworkInterface",
      "ec2:Describe*",
      "ec2:DetachNetworkInterface",
      "ec2:ModifyNetworkInterfaceAttribute",
      "ec2:UnassignPrivateIpAddresses",
      "tag:GetResources"
    ]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "cilium_irsa" {
  name   = "${local.env}-cilium-irsa"
  path   = "/"
  policy = data.aws_iam_policy_document.cilium_irsa.json
}

module "cilium_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "5.34.0"

  role_name_prefix = "${local.env}-cilium"

  role_policy_arns = {
    cilium = aws_iam_policy.cilium_irsa.arn
  }

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:cilium"]
    }
  }
}

# ----------------------------------------------------------------------------
# HELM RELEASE: Cilium with ENI IPAM (EKS Pod Identity + IRSA)
# ----------------------------------------------------------------------------
resource "helm_release" "cilium" {
  name       = "cilium"
  repository = "https://helm.cilium.io/"
  chart      = "cilium"
  version    = "1.17.4"
  namespace  = "kube-system"

  values = [yamlencode({
    tolerations = [
      {
        operator = "Exists"
      }
    ]

    kubeProxyReplacement = "strict"

    ipam = {
      mode = "eni"
    }

    eni = {
      enabled                      = true
      updateEC2AdapterLimitViaAPI = true
      awsReleaseExcessIPs         = false
      awsEnablePrefixDelegation   = true
    }

    serviceAccount = {
      create = true
      name   = "cilium"
      annotations = {
        "eks.amazonaws.com/role-arn" = module.cilium_irsa.iam_role_arn
      }
    }

    podIdentity = {
      enabled = true
    }



    bpf = {
      masquerade  = true
      hostRouting = true
    }

    loadBalancer = {
      algorithm = "maglev"
      mode      = "dsr"
    }

    k8sServiceHost = "${module.eks.cluster_endpoint}"
    k8sServicePort = "443"
    routingMode    = "direct"
    cluster = {
      name = "${local.env}-eks"
    }

    bandwidthManager = {
      enabled = true
      bbr     = true
    }

    encryption = {
      enabled = false
      type    = "wireguard"
    }
  })]
}

# Self-managed EKS Pod Identity Agent installation using Helm

# CoreDNS Helm chart
resource "helm_release" "coredns" {
  name       = "coredns"
  repository = "https://coredns.github.io/helm"
  chart      = "coredns"
  namespace  = "kube-system"
  version    = "1.40.0" # Updated to latest stable from https://github.com/coredns/helm

  set {
    name  = "replicaCount"
    value = 1
  }

  depends_on = [
    module.eks.cluster_id,
    helm_release.cilium
  ]
}

# EKS Pod Identity Agent
resource "helm_release" "eks_pod_identity_agent" {
  name       = "eks-pod-identity-agent"
  repository = "https://aws.github.io/eks-charts"
  chart      = "eks-pod-identity-agent"
  namespace  = "kube-system"
  version    = "0.1.0" # 📌 Check if there's a newer version at: https://github.com/aws/eks-charts/tree/master/stable/eks-pod-identity-agent

  depends_on = [
    module.eks.cluster_id,
    helm_release.cilium
  ]
}



