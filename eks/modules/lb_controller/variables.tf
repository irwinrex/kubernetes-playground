variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where the cluster is running"
  type        = string
}

variable "tags" {
  description = "Tags"
  type        = map(string)
  default     = {}
}

variable "controller_version" {
  description = "AWS Load Balancer Controller Helm chart version"
  type        = string
  default     = "1.11.0"
}

variable "feature_gates" {
  description = "Feature gates for the controller"
  type        = string
  default     = "NLBGatewayAPI=true,ALB=true"
}

variable "node_selector" {
  description = "Node selector for the controller pods"
  type        = string
  default     = "node-group"
}

variable "tolerations" {
  description = "Tolerations for the controller pods"
  type = list(object({
    key      = string
    operator = string
    value    = string
    effect   = string
  }))
  default = [
    { key = "node-type", operator = "Equal", value = "node-group", effect = "NoSchedule" },
    { key = "node.cilium.io/agent-not-ready", operator = "Equal", value = "true", effect = "NoExecute" }
  ]
}

variable "resources" {
  description = "Resource requests and limits for the controller"
  type = object({
    requests = object({ cpu = string, memory = string })
    limits   = object({ cpu = string, memory = string })
  })
  default = {
    requests = { cpu = "100m", memory = "128Mi" }
    limits   = { cpu = "200m", memory = "256Mi" }
  }
}