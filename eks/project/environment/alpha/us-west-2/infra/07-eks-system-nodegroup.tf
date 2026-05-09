# Managed Node Group (Phase 2: Depends on Cilium)
module "eks_node_group" {
  source  = "terraform-aws-modules/eks/aws//modules/eks-managed-node-group"
  version = "~> 21.18.0"

  name               = "${local.prefix_name}-nodes"
  cluster_name       = "${local.prefix_name}-eks"
  kubernetes_version = var.kubernetes_version

  cluster_service_cidr = module.eks.cluster_service_cidr
  cluster_ip_family    = module.eks.cluster_ip_family

  subnet_ids = module.vpc.private_subnet_ids

  cluster_primary_security_group_id = module.eks.cluster_primary_security_group_id
  vpc_security_group_ids            = [module.eks.node_security_group_id, module.vpc.security_group_overlay_id]

  iam_role_name = "${local.prefix_name}-eks-node"
  iam_role_additional_policies = {
    worker_node = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
    ecr_read    = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
    ssm         = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  }

  ami_type       = "BOTTLEROCKET_ARM_64"
  instance_types = var.system_node_instance_types
  min_size       = var.system_node_min_size
  max_size       = var.system_node_max_size
  desired_size   = var.system_node_desired_size

  labels = {
    "node-type" = "node-group"
  }

  # Bottlerocket specific storage configuration
  block_device_mappings = {
    xvda = {
      device_name = "/dev/xvda"
      ebs = {
        volume_size           = 10
        volume_type           = "gp3"
        iops                  = 3000
        throughput            = 125
        encrypted             = true
        delete_on_termination = true
      }
    }
    xvdb = {
      device_name = "/dev/xvdb"
      ebs = {
        volume_size           = 20
        volume_type           = "gp3"
        iops                  = 3000
        throughput            = 125
        encrypted             = true
        delete_on_termination = true
      }
    }
  }

  metadata_options = {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
    instance_metadata_tags      = "enabled"
    http_protocol_ipv6          = "disabled" # Prefer IPv4 for metadata in dual-stack VPC
  }

  taints = {
    system = {
      key    = "node-type"
      value  = "node-group"
      effect = "NO_SCHEDULE"
    }
    cilium = {
      key    = "node.cilium.io/agent-not-ready"
      value  = "true"
      effect = "NO_EXECUTE"
    }
  }

  # Ensure nodes wait for Cilium to be active
  depends_on = [
    module.cilium
  ]

  tags = local.common_tags
}
