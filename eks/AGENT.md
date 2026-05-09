# Project History: Equipo EKS Hardening & Optimization

## Session Summary (May 2026)
This session focused on transforming a failing EKS deployment into a hardened, **IPv4-preferable dual-stack** environment. We resolved critical blockers across networking, storage, IAM, and component scheduling while enforcing a **Zero-Trust** security posture with mandatory mTLS.

---

## 🏗️ Architecture Source of Truth

### 1. Dual-Stack Networking Model
*   **VPC**: Fully dual-stack with unique `/64` IPv6 prefixes (Private: `0-2`, Public: `10-12`) to avoid CIDR conflicts.
*   **Cluster IP Family**: Set to `ipv4` (IPv4-preferable). Internal services and control plane communicate via IPv4.
*   **Subnet Config**: Enabled `assign_ipv6_address_on_creation = true` for EKS node readiness.
*   **VPC Endpoints**: Hardened Interface Endpoints (EC2, EKS, STS, ECR) with explicit IAM role allowlists, now including the Karpenter controller.

### 2. Node Infrastructure (Bottlerocket ARM64)
*   **Standardization**: Unified all static infrastructure nodes under the **`node-type=system`** label/taint, eliminating legacy `infra` naming.
*   **Storage Fix**: Explicitly mapped `/dev/xvda` (OS, 10GB) and `/dev/xvdb` (Data, 20GB) to resolve `InvalidDiskCapacity` errors.
*   **IAM Foundation**: Managed via **EKS Pod Identity** at the pod level for CNI, EBS-CSI, and application workloads.

### 3. Cilium & SPIRE (Zero-Trust)
*   **Mandatory mTLS**: Enforced cryptographic pod-to-pod authentication via SPIRE in the **Cilium Clusterwide Network Policy**.
*   **SPIRE Resilience**: Increased CPU/Memory limits and tuned readiness/liveness probes to handle initialization overhead without timeouts.
*   **Global Policy**: Implemented `cilium-cluster-wide-policy.yaml` which consolidates AWS API rules, enables host-level health probes, and defaults to deny for all unauthenticated traffic.
*   **Encryption**: WireGuard enabled for node-to-node data protection.

### 4. Karpenter Implementation (Dynamic Scaling)
*   **Pod Identity Native**: Fully migrated to EKS Pod Identity for the Karpenter controller, eliminating IRSA and OIDC dependencies.
*   **Node Security**: Restricted `ec2:TerminateInstances` permissions to only allow the deletion of nodes tagged with `karpenter.sh/nodepool`.
*   **Discovery Strategy**: Automated `karpenter.sh/discovery` tagging for VPC subnets and EKS security groups.
*   **Stability**: Pinned critical system components to **On-Demand** system nodes; used Karpenter for dynamic Spot/On-Demand expansion.

### 5. Compliance & Policy
*   **Network Segmentation**: Excluded `kube-system`, `cilium-spire`, and `karpenter` from global deny policies to prevent bootstrap deadlocks.
*   **EKS Access**: Enabled **Access Entries** for Karpenter-managed nodes to ensure they can automatically join the cluster.

---

## 🛠️ Operational Commands

```bash
# Apply full infrastructure
cd equipo/environment/alpha/us-west-2/infra
terraform apply

# Refresh credentials (Required after cluster replacement)
aws eks update-kubeconfig --name equipo-alpha-eks --region us-west-2

# Monitor Cilium & mTLS Health
cilium status
hubble observe --follow --output json | jq 'select(.l7.type == "auth")'
```

## 🛡️ Compliance Matrix (HIPAA/HiTrust)
| Requirement | Implementation |
|-------------|----------------|
| Encryption at Rest | AWS KMS (EKS & EBS) |
| Encryption in Transit | WireGuard + SPIRE mTLS |
| Network Segmentation | Cilium Clusterwide Policy (mTLS Mandatory) |
| Observability/Audit | Hubble + CloudWatch + S3 Object Lock |
| Identity Management | EKS Pod Identity + SPIRE |
