locals {
  name = var.name
}

data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "s3_vpc_endpoint" {
  statement {
    sid    = "AllowPodAccess"
    effect = "Allow"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["s3:*"]

    resources = ["*"]

    condition {
      test     = "ArnLike"
      variable = "aws:PrincipalArn"
      values   = var.pod_role_arns
    }
  }

  statement {
    sid    = "AllowECRImageLayers"
    effect = "Allow"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["s3:GetObject"]

    resources = [
      # ECR layer bucket — regional
      "arn:aws:s3:::prod-${var.aws_region}-starport-layer-bucket/*",

      # ECR public layer bucket
      "arn:aws:s3:::prod-us-east-1-starport-layer-bucket/*",

      # ECR API manifests bucket
      "arn:aws:s3:::*.${var.aws_region}.ecr/*",

      # EKS system images
      "arn:aws:s3:::amazon-eks-*/*",
      "arn:aws:s3:::amazonlinux-2-repos-${var.aws_region}/*",
    ]
  }
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.6.1"

  name = local.name
  cidr = var.cidr

  azs = var.azs

  private_subnets = [for i in range(length(var.azs)) : cidrsubnet(var.cidr, 4, i)]
  public_subnets  = [for i in range(length(var.azs)) : cidrsubnet(var.cidr, 4, i + 10)]

  enable_nat_gateway   = true
  single_nat_gateway   = var.single_nat_gateway
  enable_dns_hostnames = true
  enable_dns_support   = true

  # IPv6
  enable_ipv6 = var.enable_ipv6
  private_subnet_ipv6_prefixes = var.private_subnet_ipv6_prefixes
  public_subnet_ipv6_prefixes = var.public_subnet_ipv6_prefixes

  private_subnet_assign_ipv6_address_on_creation = var.private_subnet_assign_ipv6_address_on_creation
  public_subnet_assign_ipv6_address_on_creation  = var.public_subnet_assign_ipv6_address_on_creation

  create_igw = true

  # Flow Logs
  enable_flow_log                      = true
  flow_log_log_format                  = "$${version} $${account-id} $${interface-id} $${srcaddr} $${dstaddr} $${srcport} $${dstport} $${protocol} $${packets} $${bytes} $${start} $${end} $${action} $${log-status} $${vpc-id} $${subnet-id} $${instance-id} $${tcp-flags} $${type} $${pkt-srcaddr} $${pkt-dstaddr} $${region} $${az-id} $${sublocation-type} $${sublocation-id} $${pkt-src-aws-service} $${pkt-dst-aws-service} $${flow-direction} $${traffic-path}"
  create_flow_log_cloudwatch_log_group = false
  create_flow_log_cloudwatch_iam_role  = false
  flow_log_destination_type            = "cloud-watch-logs"
  flow_log_destination_arn             = var.create_flow_log_group ? aws_cloudwatch_log_group.flow_logs[0].arn : data.aws_cloudwatch_log_group.flow_logs[0].arn
  flow_log_cloudwatch_iam_role_arn     = var.create_flow_log_iam_role ? aws_iam_role.flow_logs[0].arn : data.aws_iam_role.flow_logs[0].arn

  putin_khuylo = var.eks_description

  tags = var.tags
}

resource "aws_ec2_tag" "private_subnet_cluster_tag" {
  count       = length(module.vpc.private_subnets)
  resource_id = module.vpc.private_subnets[count.index]
  key         = "kubernetes.io/cluster/${var.cluster_name}"
  value       = "owned"
}

resource "aws_ec2_tag" "private_subnet_karpenter_tag" {
  count       = length(module.vpc.private_subnets)
  resource_id = module.vpc.private_subnets[count.index]
  key         = "karpenter.sh/discovery"
  value       = var.cluster_name
}

resource "aws_ec2_tag" "private_subnet_internal_elb_tag" {
  count       = length(module.vpc.private_subnets)
  resource_id = module.vpc.private_subnets[count.index]
  key         = "kubernetes.io/role/internal-elb"
  value       = "1"
}

resource "aws_ec2_tag" "public_subnet_cluster_tag" {
  count       = length(module.vpc.public_subnets)
  resource_id = module.vpc.public_subnets[count.index]
  key         = "kubernetes.io/cluster/${var.cluster_name}"
  value       = "owned"
}

resource "aws_ec2_tag" "public_subnet_elb_tag" {
  count       = length(module.vpc.public_subnets)
  resource_id = module.vpc.public_subnets[count.index]
  key         = "kubernetes.io/role/elb"
  value       = "1"
}

module "vpc_endpoints" {
  source  = "terraform-aws-modules/vpc/aws//modules/vpc-endpoints"
  version = "~> 6.6.1"

  vpc_id = module.vpc.vpc_id

  create_security_group      = true
  security_group_name        = "${local.name}-vpc-endpoints"
  security_group_description = "Security group for VPC interface endpoints"
  security_group_rules = {
    ingress_nodes = {
      description      = "Allow nodes to access VPC endpoints"
      type             = "ingress"
      from_port        = 443
      to_port          = 443
      protocol         = "tcp"
      cidr_blocks      = [var.cidr]
      ipv6_cidr_blocks = [module.vpc.vpc_ipv6_cidr_block]
    }
  }

  endpoints = {
    s3 = {
      service      = "s3"
      service_type = "Gateway"
      route_table_ids = flatten([
        module.vpc.private_route_table_ids,
        module.vpc.public_route_table_ids
      ])
      policy = data.aws_iam_policy_document.s3_vpc_endpoint.json
      tags   = { Name = "${local.name}-s3-gw" }
    },
    ec2 = {
      service             = "ec2"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy = length(var.pod_role_arns) > 0 ? jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Action    = "ec2:*"
            Effect    = "Allow"
            Principal = "*"
            Resource  = "*"
            Condition = {
              ArnLike = {
                "aws:PrincipalArn" = var.pod_role_arns
              }
            }
          }
        ]
      }) : null
    },
    ecr_api = {
      service             = "ecr.api"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy = length(var.pod_role_arns) > 0 ? jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Action    = "ecr:*"
            Effect    = "Allow"
            Principal = "*"
            Resource  = "*"
            Condition = {
              ArnLike = {
                "aws:PrincipalArn" = var.pod_role_arns
              }
            }
          }
        ]
      }) : null
    },
    ecr_dkr = {
      service             = "ecr.dkr"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy = length(var.pod_role_arns) > 0 ? jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Action    = "ecr:*"
            Effect    = "Allow"
            Principal = "*"
            Resource  = "*"
            Condition = {
              ArnLike = {
                "aws:PrincipalArn" = var.pod_role_arns
              }
            }
          }
        ]
      }) : null
    },
    sts = {
      service             = "sts"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy = length(var.pod_role_arns) > 0 ? jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Action    = "sts:AssumeRole*"
            Effect    = "Allow"
            Principal = "*"
            Resource  = "*"
            Condition = {
              ArnLike = {
                "aws:PrincipalArn" = var.pod_role_arns
              }
            }
          }
        ]
      }) : null
    },
    logs = {
      service             = "logs"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy = length(var.pod_role_arns) > 0 ? jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Action    = "logs:*"
            Effect    = "Allow"
            Principal = "*"
            Resource  = "*"
            Condition = {
              ArnLike = {
                "aws:PrincipalArn" = var.pod_role_arns
              }
            }
          }
        ]
      }) : null
    },
    monitoring = {
      service             = "monitoring"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy = length(var.pod_role_arns) > 0 ? jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Action    = "monitoring:*"
            Effect    = "Allow"
            Principal = "*"
            Resource  = "*"
            Condition = {
              ArnLike = {
                "aws:PrincipalArn" = var.pod_role_arns
              }
            }
          }
        ]
      }) : null
    },
    eks = {
      service             = "eks"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy = length(var.pod_role_arns) > 0 ? jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Action    = "eks:*"
            Effect    = "Allow"
            Principal = "*"
            Resource  = "*"
            Condition = {
              ArnLike = {
                "aws:PrincipalArn" = var.pod_role_arns
              }
            }
          }
        ]
      }) : null
    },
    kms = {
      service             = "kms"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy = length(var.pod_role_arns) > 0 ? jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Action    = "kms:*"
            Effect    = "Allow"
            Principal = "*"
            Resource  = "*"
            Condition = {
              ArnLike = {
                "aws:PrincipalArn" = var.pod_role_arns
              }
            }
          }
        ]
      }) : null
    },
    ssm = {
      service             = "ssm"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy = length(var.pod_role_arns) > 0 ? jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Action    = "ssm:*"
            Effect    = "Allow"
            Principal = "*"
            Resource  = "*"
            Condition = {
              ArnLike = {
                "aws:PrincipalArn" = var.pod_role_arns
              }
            }
          }
        ]
      }) : null
    }
  }

  tags = var.tags
}

data "aws_cloudwatch_log_group" "flow_logs" {
  count = var.create_flow_log_group ? 0 : 1
  name  = "/aws/vpc-flow-logs/${local.name}"
}

resource "aws_cloudwatch_log_group" "flow_logs" {
  count             = var.create_flow_log_group ? 1 : 0
  name              = "/aws/vpc-flow-logs/${local.name}"
  retention_in_days = var.flow_log_retention_days

  tags = var.tags
}

data "aws_iam_role" "flow_logs" {
  count = var.create_flow_log_iam_role ? 0 : 1
  name  = "${local.name}-flow-logs-role"
}

resource "aws_iam_role" "flow_logs" {
  count = var.create_flow_log_iam_role ? 1 : 0
  name  = "${local.name}-flow-logs-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "vpc-flow-logs.amazonaws.com"
      }
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "flow_logs" {
  count = var.create_flow_log_iam_role ? 1 : 0
  name  = "${local.name}-flow-logs-policy"
  role  = aws_iam_role.flow_logs[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams",
        ]
        Effect   = "Allow"
        Resource = "*"
      },
    ]
  })
}

# Hubble Flow Logs S3 Bucket with Object Lock
resource "aws_s3_bucket" "hubble_flows" {
  bucket        = "${local.name}-hubble-flows"
  force_destroy = false

  tags = var.tags
}

resource "aws_s3_bucket_versioning" "hubble" {
  bucket = aws_s3_bucket.hubble_flows.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_object_lock_configuration" "hubble" {
  bucket = aws_s3_bucket.hubble_flows.id

  rule {
    default_retention {
      mode  = "COMPLIANCE" # Immutable, even for admins
      years = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.hubble]
}

resource "aws_security_group" "cilium_overlay" {
  name        = "${local.name}-cilium-overlay"
  description = "Security group for Cilium overlay and WireGuard traffic"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description      = "Cilium health checks"
    protocol         = "tcp"
    from_port        = 4240
    to_port          = 4240
    cidr_blocks      = [var.cidr]
    ipv6_cidr_blocks = [module.vpc.vpc_ipv6_cidr_block]
    self             = true
  }

  ingress {
    description      = "ICMP for DSR path discovery"
    protocol         = "icmp"
    from_port        = -1
    to_port          = -1
    cidr_blocks      = [var.cidr]
    ipv6_cidr_blocks = [module.vpc.vpc_ipv6_cidr_block]
    self             = true
  }

  ingress {
    description      = "WireGuard encryption"
    protocol         = "udp"
    from_port        = 51871
    to_port          = 51871
    cidr_blocks      = [var.cidr]
    ipv6_cidr_blocks = [module.vpc.vpc_ipv6_cidr_block]
    self             = true
  }

  ingress {
    description      = "Hubble relay"
    protocol         = "tcp"
    from_port        = 4244
    to_port          = 4245
    cidr_blocks      = [var.cidr]
    ipv6_cidr_blocks = [module.vpc.vpc_ipv6_cidr_block]
    self             = true
  }

  egress {
    description      = "All outbound"
    protocol         = -1
    from_port        = 0
    to_port          = 0
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }

  tags = var.tags
}
