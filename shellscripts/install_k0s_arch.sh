#!/bin/bash
# ------------------------------------------------------------------------------------------
# Kubernetes Platform Installer (Resilient Version)
# Stack: k0s v1.31, Cilium 1.16, HAProxy, Cert-Manager
# Features:
#  - Auto-install kubectl, helm, cilium-cli
#  - k0s single-node controller+worker
#  - Cilium (kube-proxy replacement)
#  - HAProxy API LB
#  - Cert-Manager + ClusterIssuer
#  - HAProxy Ingress Controller
#  - Taint-aware: tolerations for master/control-plane taints
# ------------------------------------------------------------------------------------------

set -o pipefail
set -o nounset

# --- Versions / Config ---
K0S_VERSION="v1.31.3+k0s.0"
CILIUM_VERSION="1.16.4"
CERT_MANAGER_VERSION="v1.16.2"
HAPROXY_INGRESS_VERSION="1.45.0"

LB_PORT=6443      # External API via HAProxy
K0S_API_PORT=6444 # Internal k0s API

LOG_FILE="/var/log/k8s-install.log"
K0S_CONFIG="/etc/k0s/k0s.yaml"
K0S_BIN="/usr/local/bin/k0s"

# Taints used on control-plane node
MASTER_TAINT_KEY="node-role.kubernetes.io/master"
CONTROL_TAINT_KEY="node-role.kubernetes.io/control-plane"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log() { echo -e "${GREEN}[INFO]  $(date +'%T')${NC} $1" | tee -a "$LOG_FILE"; }
warn() { echo -e "${YELLOW}[WARN]  $(date +'%T')${NC} $1" | tee -a "$LOG_FILE"; }
error() { echo -e "${RED}[FAIL]  $(date +'%T')${NC} $1" | tee -a "$LOG_FILE" >&2; }
step() { echo -e "\n${CYAN}>>> STEP: $1${NC}" | tee -a "$LOG_FILE"; }

run_with_retry() {
  local max_attempts=3 timeout=10 attempt=1
  while [ $attempt -le $max_attempts ]; do
    echo -n "Attempt $attempt/$max_attempts: "
    if eval "$*"; then
      echo "Success."
      return 0
    fi
    echo "Failed."
    warn "Retrying in $timeout sec..."
    sleep $timeout
    ((attempt++))
  done
  error "Failed after $max_attempts attempts: $*"
  return 1
}

# --- Root check ---
if [ "$EUID" -ne 0 ]; then
  error "Must run as root"
  exit 1
fi

# --- 1. Host IP detection ---
step "1. Detecting Host IP"
HOST_IP=$(ip route get 1.1.1.1 2>/dev/null | grep -oP 'src \K\S+' || true)
if [[ -z "${HOST_IP}" || "${HOST_IP}" == "127.0.0.1" ]]; then
  HOST_IP=$(hostname -I | awk '{print $1}')
fi
if [[ -z "${HOST_IP}" ]]; then
  error "Unable to detect Host IP"
  exit 1
fi
log "HOST_IP: ${HOST_IP}"

# --- 2. System dependencies ---
step "2. Installing system dependencies"
if [ -f /etc/debian_version ]; then
  apt-get update -qq
  apt-get install -y -qq curl wget jq openssl socat conntrack netcat-openbsd tar haproxy
elif [ -f /etc/arch-release ]; then
  pacman -Syu --noconfirm
  pacman -S --noconfirm curl wget jq openssl socat conntrack-tools openbsd-netcat tar haproxy
elif [ -f /etc/redhat-release ]; then
  yum install -y curl wget jq openssl socat conntrack nmap-ncat tar haproxy
else
  error "Unsupported OS"
  exit 1
fi

cat <<EOF >/etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF
modprobe overlay || true
modprobe br_netfilter || true

cat <<EOF >/etc/sysctl.d/99-k8s.conf
net.ipv4.ip_forward                 = 1
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
EOF
sysctl --system &>>"$LOG_FILE" || true

swapoff -a || true

# --- 3. kubectl ---
step "3. Installing kubectl (if missing)"
if ! command -v kubectl &>/dev/null; then
  curl -sSL "https://dl.k8s.io/release/$(curl -sSL https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" \
    -o /usr/local/bin/kubectl
  chmod +x /usr/local/bin/kubectl
fi
log "kubectl: $(kubectl version --client --short 2>/dev/null || echo 'installed')"

# --- 4. Helm ---
step "4. Installing Helm (if missing)"
if ! command -v helm &>/dev/null; then
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash &>>"$LOG_FILE"
fi
log "helm: $(helm version --short 2>/dev/null || echo 'installed')"

# --- 5. Cilium CLI (latest) ---
step "5. Installing Cilium CLI (if missing)"
if ! command -v cilium &>/dev/null; then
  tmpdir=$(mktemp -d)
  ASSET_URL="https://github.com/cilium/cilium-cli/releases/latest/download/cilium-linux-amd64.tar.gz"
  log "Downloading Cilium CLI from: ${ASSET_URL}"
  if curl -fsSL "${ASSET_URL}" -o "${tmpdir}/cilium.tgz"; then
    tar -xzf "${tmpdir}/cilium.tgz" -C "${tmpdir}" &&
      mv "${tmpdir}/cilium" /usr/local/bin/cilium &&
      chmod +x /usr/local/bin/cilium
    log "Installed cilium CLI to /usr/local/bin/cilium"
  else
    warn "Failed to download Cilium CLI. Skipping CLI install; will rely on Helm-only Cilium."
  fi
  rm -rf "${tmpdir}"
else
  log "cilium CLI already present: $(command -v cilium)"
fi

# --- 6. k0s install ---
step "6. Installing k0s"
if [ ! -f "$K0S_BIN" ]; then
  curl -sSLf "https://github.com/k0sproject/k0s/releases/download/${K0S_VERSION}/k0s-${K0S_VERSION}-amd64" \
    -o "$K0S_BIN"
  chmod +x "$K0S_BIN"
fi

mkdir -p /etc/k0s
cat <<EOF >${K0S_CONFIG}
apiVersion: k0s.k0sproject.io/v1beta1
kind: ClusterConfig
metadata:
  name: k0s
spec:
  api:
    address: ${HOST_IP}
    port: ${K0S_API_PORT}
    externalAddress: ${HOST_IP}
    sans: [ "${HOST_IP}", "127.0.0.1", "localhost" ]
  network:
    provider: custom
    kubeProxy:
      disabled: true
EOF

"$K0S_BIN" install controller --enable-worker -c ${K0S_CONFIG} --force &>>"$LOG_FILE"
"$K0S_BIN" start &>>"$LOG_FILE"

log "Waiting for k0s API on ${HOST_IP}:${K0S_API_PORT}..."
until nc -z "${HOST_IP}" "${K0S_API_PORT}"; do
  sleep 2
done
log "k0s API is up on ${K0S_API_PORT}"

# --- 7. Host HAProxy for API LB (before any Helm/kubectl) ---
step "7. Configuring Host HAProxy for Kubernetes API"

if [ -f /etc/haproxy/haproxy.cfg ] && [ ! -f /etc/haproxy/haproxy.cfg.bak ]; then
  cp /etc/haproxy/haproxy.cfg /etc/haproxy/haproxy.cfg.bak
fi

cat <<EOF >/etc/haproxy/haproxy.cfg
global
  daemon
  maxconn 256

defaults
  mode tcp
  timeout client 50s
  timeout server 50s
  timeout connect 5s

frontend k8s_api
  bind *:${LB_PORT}
  default_backend k0s_control_plane

backend k0s_control_plane
  balance roundrobin
  option tcp-check
  server controller-1 ${HOST_IP}:${K0S_API_PORT} check fall 3 rise 2
EOF

systemctl restart haproxy &>>"$LOG_FILE" || true
systemctl enable haproxy &>>"$LOG_FILE" || true

log "Waiting for HAProxy API LB on ${HOST_IP}:${LB_PORT}..."
until nc -z "${HOST_IP}" "${LB_PORT}"; do
  sleep 2
done
log "HAProxy API LB listening on ${HOST_IP}:${LB_PORT}"

# --- 8. kubeconfig via k0s, wired to HAProxy LB ---
step "8. Configuring kubeconfig for HAProxy LB"
mkdir -p ~/.kube

# Generate admin kubeconfig from k0s
"$K0S_BIN" kubeconfig admin >~/.kube/config

# Point kubectl to HAProxy load balancer endpoint
kubectl --kubeconfig ~/.kube/config config set clusters.kubernetes.server "https://${HOST_IP}:${LB_PORT}" >/dev/null

chmod 600 ~/.kube/config
export KUBECONFIG=~/.kube/config

log "kubeconfig now points to: https://${HOST_IP}:${LB_PORT}"

log "Waiting for node to become Ready..."
kubectl wait node --all --for=condition=Ready --timeout=300s &>>"$LOG_FILE" ||
  warn "Node did not become Ready within timeout"

# --- 9. Cilium install (with tolerations) ---
step "9. Installing Cilium (dataplane, kube-proxy replacement)"
helm repo add cilium https://helm.cilium.io/ &>>"$LOG_FILE"
helm repo update &>>"$LOG_FILE"

run_with_retry helm upgrade --install cilium cilium/cilium \
  --version ${CILIUM_VERSION} \
  --namespace kube-system \
  --set kubeProxyReplacement=true \
  --set k8sServiceHost=${HOST_IP} \
  --set k8sServicePort=${LB_PORT} \
  --set bpf.masquerade=true \
  --set hubble.relay.enabled=true \
  --set hubble.ui.enabled=true \
  --set hubble.relay.replicas=1 \
  --set hubble.ui.replicas=1 \
  --set operator.replicas=1 \
  --set tolerations[0].key="${MASTER_TAINT_KEY}" \
  --set tolerations[0].operator="Exists" \
  --set tolerations[0].effect="NoSchedule" \
  --set tolerations[1].key="${CONTROL_TAINT_KEY}" \
  --set tolerations[1].operator="Exists" \
  --set tolerations[1].effect="NoSchedule" \
  --set operator.tolerations[0].key="${MASTER_TAINT_KEY}" \
  --set operator.tolerations[0].operator="Exists" \
  --set operator.tolerations[0].effect="NoSchedule" \
  --set operator.tolerations[1].key="${CONTROL_TAINT_KEY}" \
  --set operator.tolerations[1].operator="Exists" \
  --set operator.tolerations[1].effect="NoSchedule" \
  --set hubble.relay.tolerations[0].key="${MASTER_TAINT_KEY}" \
  --set hubble.relay.tolerations[0].operator="Exists" \
  --set hubble.relay.tolerations[0].effect="NoSchedule" \
  --set hubble.relay.tolerations[1].key="${CONTROL_TAINT_KEY}" \
  --set hubble.relay.tolerations[1].operator="Exists" \
  --set hubble.relay.tolerations[1].effect="NoSchedule" \
  --set hubble.ui.tolerations[0].key="${MASTER_TAINT_KEY}" \
  --set hubble.ui.tolerations[0].operator="Exists" \
  --set hubble.ui.tolerations[0].effect="NoSchedule" \
  --set hubble.ui.tolerations[1].key="${CONTROL_TAINT_KEY}" \
  --set hubble.ui.tolerations[1].operator="Exists" \
  --set hubble.ui.tolerations[1].effect="NoSchedule" \
  --set encryption.enabled=true \
  --set encryption.type=wireguard \
  --set hubble.tls.enabled=true \
  --wait --timeout 10m \
  &>>"$LOG_FILE"

log "Validating Cilium dataplane"
if command -v cilium &>/dev/null; then
  cilium status --wait 120s || warn "Cilium dataplane wait timeout, continuing..."
else
  warn "cilium CLI missing, skipping dataplane status check."
fi

# --- 10. Cert-Manager (with tolerations, incl. startupapicheck) ---
step "10. Installing Cert-Manager"
helm repo add jetstack https://charts.jetstack.io &>>"$LOG_FILE"
helm repo update &>>"$LOG_FILE"

run_with_retry helm upgrade --install cert-manager jetstack/cert-manager \
  --namespace cert-manager --create-namespace \
  --version ${CERT_MANAGER_VERSION} \
  --set crds.enabled=true \
  --set tolerations[0].key="${MASTER_TAINT_KEY}" \
  --set tolerations[0].operator="Exists" \
  --set tolerations[0].effect="NoSchedule" \
  --set tolerations[1].key="${CONTROL_TAINT_KEY}" \
  --set tolerations[1].operator="Exists" \
  --set tolerations[1].effect="NoSchedule" \
  --set cainjector.tolerations[0].key="${MASTER_TAINT_KEY}" \
  --set cainjector.tolerations[0].operator="Exists" \
  --set cainjector.tolerations[0].effect="NoSchedule" \
  --set cainjector.tolerations[1].key="${CONTROL_TAINT_KEY}" \
  --set cainjector.tolerations[1].operator="Exists" \
  --set cainjector.tolerations[1].effect="NoSchedule" \
  --set webhook.tolerations[0].key="${MASTER_TAINT_KEY}" \
  --set webhook.tolerations[0].operator="Exists" \
  --set webhook.tolerations[0].effect="NoSchedule" \
  --set webhook.tolerations[1].key="${CONTROL_TAINT_KEY}" \
  --set webhook.tolerations[1].operator="Exists" \
  --set webhook.tolerations[1].effect="NoSchedule" \
  --set startupapicheck.tolerations[0].key="${MASTER_TAINT_KEY}" \
  --set startupapicheck.tolerations[0].operator="Exists" \
  --set startupapicheck.tolerations[0].effect="NoSchedule" \
  --set startupapicheck.tolerations[1].key="${CONTROL_TAINT_KEY}" \
  --set startupapicheck.tolerations[1].operator="Exists" \
  --set startupapicheck.tolerations[1].effect="NoSchedule" \
  --wait --timeout 10m \
  &>>"$LOG_FILE"
