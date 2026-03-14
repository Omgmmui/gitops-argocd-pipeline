#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# setup.sh — Bootstrap the full GitOps stack on a local machine
#
# Prerequisites:
#   - Docker Desktop or Rancher Desktop running
#   - kubectl installed
#   - curl installed
#
# Run with: chmod +x scripts/setup.sh && ./scripts/setup.sh
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${GREEN}[setup]${NC} $1"; }
warn() { echo -e "${YELLOW}[warn]${NC} $1"; }

# ── 1. Install k3d (lightweight k3s in Docker) ───────────────────────────────
if ! command -v k3d &>/dev/null; then
  log "Installing k3d..."
  curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash
else
  log "k3d already installed — skipping"
fi

# ── 2. Create a local cluster ────────────────────────────────────────────────
log "Creating k3d cluster 'gitops-demo'..."
k3d cluster create gitops-demo \
  --port "8080:80@loadbalancer" \
  --agents 2 \
  || warn "Cluster may already exist — continuing"

kubectl config use-context k3d-gitops-demo

# ── 3. Install nginx ingress controller ──────────────────────────────────────
log "Installing nginx ingress controller..."
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/cloud/deploy.yaml
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=90s

# ── 4. Install ArgoCD ────────────────────────────────────────────────────────
log "Installing ArgoCD..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

log "Waiting for ArgoCD to be ready (this takes ~60s)..."
kubectl wait --namespace argocd \
  --for=condition=available deployment/argocd-server \
  --timeout=120s

# ── 5. Get ArgoCD initial admin password ─────────────────────────────────────
ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d)

# ── 6. Port-forward ArgoCD UI ────────────────────────────────────────────────
log "Starting ArgoCD port-forward on http://localhost:8888 ..."
kubectl port-forward svc/argocd-server -n argocd 8888:443 &>/dev/null &

echo ""
echo "──────────────────────────────────────────────────"
echo " ArgoCD UI:      https://localhost:8888"
echo " Username:       admin"
echo " Password:       ${ARGOCD_PASSWORD}"
echo "──────────────────────────────────────────────────"
echo ""
log "Next step: update argocd/application.yaml with your GitHub repo URL"
log "Then run:  kubectl apply -f argocd/application.yaml -n argocd"
