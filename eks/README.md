# Equipo EKS: Hardened Dual-Stack eBPF Infrastructure

This repository defines a production-grade, **HIPAA-compliant** EKS cluster architecture. It leverages **Cilium eBPF** for advanced networking and security, **SPIRE** for identity management, and **WireGuard** for transparent data-in-transit encryption.

## 🏗️ Architecture Overview

The cluster follows an **IPv4-Preferable Dual-Stack** design. This ensures maximum compatibility with existing IPv4 tools and services while being fully prepared for IPv6 workloads.

### 1. Networking Model (Dual-Stack)
- **VPC & Subnets**: A fully dual-stack VPC with both IPv4 and IPv6 CIDRs.
- **VPC Endpoints**: Hardened Interface Endpoints (EC2, EKS, STS, ECR) with role-based access control to prevent exfiltration.
- **Pod Networking**: Managed by **Cilium in ENI Mode**. Pods receive native VPC IPs with eBPF-based acceleration.

### 2. Node Infrastructure (Bottlerocket)
- **OS**: **Bottlerocket ARM64**, container-optimized for a minimal attack surface.
- **Node Groups**:
  - **System Nodes**: Static managed nodes tagged with `node-type=system` for core infrastructure.
  - **Dynamic Nodes**: Karpenter-managed Spot and On-Demand nodes for application scaling.
- **Storage Layout**: Uses encrypted dual-volume mapping optimized for HIPAA data classification.

### 3. Security Framework (Zero-Trust)
- **mTLS (Mutual TLS)**: Mandatory for all application service-to-service communication, enforced via **SPIRE**.
- **Encryption**: **WireGuard** transparently encrypts all traffic between nodes.
- **Network Policy**: A **Cilium Clusterwide Network Policy** enforces a global default-deny posture, allowing only authenticated and infrastructure-critical traffic.
- **Identity**: Standardized on **EKS Pod Identity** for all pod-to-AWS interactions, eliminating the need for IRSA and OIDC provider management.
- **L7 Routing**: Standardized on **Cilium Gateway API** for all external and internal traffic management, replacing legacy Ingress controllers and AWS ALBs.

---

## 🛠️ Infrastructure Breakdown

### Core Modules
| Module | Responsibility |
|--------|----------------|
| `modules/vpc` | Dual-stack subnets, NAT Gateway, Hardened VPC Endpoints. |
| `modules/eks` | EKS Control Plane, KMS Encryption, Access Entries. |
| `modules/iam` | Standardized Pod Identity trust relationships. |
| `modules/cilium` | eBPF CNI, Hubble Observability, and Managed SPIRE. |
| `modules/karpenter` | Dynamic scaling with Pod Identity and restrictive termination policies. |

### Configuration Specs
| Setting | Value |
|---------|-------|
| Kubernetes | 1.35 |
| Cilium | 1.19.1 |
| AMI | Bottlerocket ARM64 |
| Authentication | EKS Pod Identity (Native) |
| mTLS | SPIRE (Mandatory) |
| Encryption | WireGuard (Enabled) |

---

## 🚀 Deployment & Operations

### Usage
```bash
# 1. Initialize and provision
cd equipo/environment/alpha/us-west-2/infra
terraform init
terraform apply

# 2. Update kubeconfig
aws eks update-kubeconfig --name equipo-alpha-eks --region us-west-2
```

### Critical Troubleshooting
- **Pod Identity**: Ensure the EKS Pod Identity Agent addon is active before deploying workloads that require AWS access.
- **Taints**: System nodes use `node-type=system:NoSchedule`. All core components include matching tolerations.
- **Policy Inconsistency**: If the Clusterwide Policy fails to apply, ensure the `vpc_cidr` and `vpc_ipv6_cidr` variables match the actual VPC state.

---

## 🛡️ Compliance & Best Practices

### HIPAA-Ready Posture
- **Data at Rest**: AWS KMS encryption for EBS and EKS secrets.
- **Data in Transit**: Mandatory WireGuard encryption + SPIRE mTLS identity verification.
- **Observability**: **Hubble** flow logging with **S3 Object Lock** for immutable audit trails.
- **Access Control**: Zero-trust networking + minimal privilege IAM roles via Pod Identity.

### Monitoring & Status
```bash
# Check Cilium & mTLS health
cilium status

# Verify authenticated flows
hubble observe --follow --output json | jq 'select(.l7.type == "auth")'

# Monitor Karpenter Scaling
kubectl logs -n karpenter -l app.kubernetes.io/name=karpenter
```
