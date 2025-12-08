#!/bin/bash
# ------------------------------------------------------------------------------------------
# Kubernetes Platform Full Uninstaller (Reverse Order Cleanup)
# Works with: k0s + Cilium + Cert-Manager + HAProxy Ingress + Helm
# ------------------------------------------------------------------------------------------

set -o nounset
set -o pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

log "Starting Kubernetes Platform Uninstaller"

# --- Confirm root ---
if [ "$EUID" -ne 0 ]; then
  error "Must run as root"
  exit 1
fi

export KUBECONFIG=$HOME/.kube/config

# --- Check kubectl connectivity ---
if command -v kubectl &>/dev/null && kubectl version --short &>/dev/null; then
  log "kubectl available. Continuing uninstall..."
else
  warn "kubectl not configured. Will continue removing binaries only."
fi

# -----------------------------
log "STEP 1: Removing HAProxy Ingress"
# -----------------------------
if command -v helm &>/dev/null; then
  helm uninstall haproxy-ingress -n ingress-controller --wait || true
  kubectl delete ns ingress-controller --force --grace-period=0 || true
fi

# -----------------------------
log "STEP 2: Removing Cert-Manager"
# -----------------------------
if command -v helm &>/dev/null; then
  helm uninstall cert-manager -n cert-manager --wait || true
  kubectl delete ns cert-manager --force --grace-period=0 || true
  kubectl delete clusterissuer selfsigned-issuer --ignore-not-found || true
fi

# -----------------------------
log "STEP 3: Removing Cilium"
# -----------------------------
if command -v cilium &>/dev/null; then
  cilium uninstall --wait || warn "cilium uninstall command failed, trying helm uninstall"
fi

if command -v helm &>/dev/null; then
  helm uninstall cilium -n kube-system --wait || true
fi

kubectl delete crds -l app=cilium --ignore-not-found || true
kubectl delete crds -l app.kubernetes.io/name=cilium --ignore-not-found || true
kubectl delete ns kube-system --force --grace-period=0 || true # safe here since k0s will recreate

# Cleanup CNI and BPF leftovers
rm -rf /var/run/cilium /var/lib/cilium /sys/fs/bpf/tc/globals/*
rm -rf /etc/cni/net.d/* /opt/cni/bin/cilium* /opt/cni/bin/bpf*

# -----------------------------
log "STEP 4: Uninstall k0s / Reset Node"
# -----------------------------
if command -v k0s &>/dev/null; then
  systemctl stop k0scontroller.service k0sworker.service 2>/dev/null || true
  systemctl disable k0scontroller.service k0sworker.service 2>/dev/null || true
  k0s reset --force || true
fi

rm -rf /etc/k0s /var/lib/k0s /var/log/k0s
rm -f /usr/local/bin/k0s

# -----------------------------
log "STEP 5: Restore / Remove HAProxy"
# -----------------------------
systemctl stop haproxy 2>/dev/null || true
systemctl disable haproxy 2>/dev/null || true

if [ -f /etc/haproxy/haproxy.cfg.bak ]; then
  mv /etc/haproxy/haproxy.cfg.bak /etc/haproxy/haproxy.cfg
fi

rm -rf /run/haproxy

# -----------------------------
log "STEP 6: Clean Helm & kubectl config"
# -----------------------------
helm repo remove cilium jetstack haproxytech 2>/dev/null || true
rm -rf ~/.cache/helm ~/.config/helm /root/.config/helm

rm -rf ~/.kube/config /root/.kube/config
rm -rf ~/.kube

# Optional remove kubectl, helm, cilium-cli
log "Remove CLI binaries? (kubectl, helm, cilium) [y/N]"
read -r remove_cli
if [[ "$remove_cli" == "y" || "$remove_cli" == "Y" ]]; then
  rm -f /usr/local/bin/kubectl /usr/local/bin/helm /usr/local/bin/cilium
fi

# -----------------------------
log "STEP 7: Flush networking & system cleanup"
# -----------------------------
ip link delete cilium_net 2>/dev/null || true
ip link delete cilium_host 2>/dev/null || true
ip link delete cilium_vxlan 2>/dev/null || true

iptables -F
iptables -t nat -F
iptables -t mangle -F
iptables -X

log "Uninstall complete: All components removed."
echo -e "${GREEN}Cluster successfully removed.${NC}"
