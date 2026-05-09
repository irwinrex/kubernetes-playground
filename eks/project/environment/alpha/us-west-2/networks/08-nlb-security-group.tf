resource "aws_security_group" "nlb" {
  name        = "${local.prefix_name}-nlb-sg"
  description = "Security group for NLB"
  vpc_id      = data.terraform_remote_state.infra.outputs.vpc_id
  tags        = local.common_tags
}

resource "aws_security_group_rule" "nlb_https_ingress" {
  type              = "ingress"
  security_group_id = aws_security_group.nlb.id
  cidr_blocks       = ["0.0.0.0/0"]
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  description       = "HTTPS from anywhere"
}

resource "aws_security_group_rule" "nlb_all_egress" {
  type              = "egress"
  security_group_id = aws_security_group.nlb.id
  cidr_blocks       = ["0.0.0.0/0"]
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  description       = "Allow all egress"
}