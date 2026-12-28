#!/usr/bin/env bash
# Create the kind cluster, install Prometheus + kube-state-metrics, deploy the healthy app.
set -euo pipefail
cd "$(dirname "$0")/.."

CLUSTER=trust-demo
if kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; then
  echo "kind cluster '$CLUSTER' already exists"
else
  kind create cluster --config kind/cluster.yaml
fi
kubectl config use-context "kind-$CLUSTER" >/dev/null

# Pull images via Docker Desktop and load them into the node (corporate TLS, offline rooms).
./scripts/preload-images.sh

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null 2>&1 || true
helm repo update >/dev/null
helm upgrade --install kps prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  --values helm/kube-prometheus-stack.values.yaml \
  --wait --timeout 10m

kubectl apply -f manifests/namespace.yaml
kubectl apply -f manifests/app-healthy.yaml
kubectl -n demo rollout status deploy/podinfo --timeout=120s

echo
echo "Healthy. podinfo answers on http://localhost:9898  (try: curl -s localhost:9898 | head)"
echo "Next: ./scripts/break.sh"
