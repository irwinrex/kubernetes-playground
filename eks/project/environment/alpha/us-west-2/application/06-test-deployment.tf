resource "kubectl_manifest" "app_deployment" {
  yaml_body = templatefile("${path.module}/manifests/deployment.yaml.tftpl", {
    app_name      = local.test_app_name
    app_namespace = local.project_namespace
    part_of       = "project"
    image_url     = "${module.ecr.repository_url}:latest"
    replicas      = 1
    container_port = local.test_app_container_port

    # Resource Allocation
    cpu_request    = "200m"
    cpu_limit      = "500m"
    memory_request = "256Mi"
    memory_limit   = "512Mi"

    # Environment Variables
    env_vars = {
      ENV = "alpha"
    }

    # Probes Configuration
    readiness_path          = "/stress/healthcheck"
    readiness_initial_delay = 10
    readiness_period        = 3

    liveness_path           = "/stress/healthcheck"
    liveness_initial_delay  = 10
    liveness_period         = 3

    # Scheduling
    tolerations = [
      {
        key    = "node-type"
        value  = "kptr-mixed"
        effect = "NoSchedule"
      },
      {
        key      = "node.cilium.io/agent-not-ready"
        operator = "Exists"
        effect   = "NoExecute"
      }
    ]
    node_selector = {
      "node-type" = "kptr-mixed"
    }
  })
}

resource "kubectl_manifest" "app_service" {
  yaml_body = templatefile("${path.module}/manifests/service.yaml.tftpl", {
    app_name      = local.test_app_name
    app_namespace = local.project_namespace
    container_port = local.test_app_container_port
  })

  depends_on = [
    kubectl_manifest.app_deployment
  ]
}
