resource "aws_security_group_rule" "cluster_node_ingress" {
  description              = "Allow nodes to reach the cluster API"
  protocol                 = "tcp"
  from_port                = 443
  to_port                  = 443
  type                     = "ingress"
  security_group_id        = module.eks.cluster_primary_security_group_id
  source_security_group_id = module.eks.node_security_group_id
}