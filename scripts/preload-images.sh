#!/usr/bin/env bash
# Pull every image the demo needs through Docker Desktop and load it into the kind node.
# Needed on laptops behind corporate TLS interception (the kind node does not trust that CA,
# Docker Desktop does) and for offline workshops. Safe to run twice.
set -euo pipefail
cd "$(dirname "$0")/.."
CLUSTER=trust-demo

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null 2>&1 || true
helm repo update >/dev/null

IMAGES=$(helm template kps prometheus-community/kube-prometheus-stack \
          --namespace monitoring --values helm/kube-prometheus-stack.values.yaml \
        | grep -E '^[[:space:]]*image:' | sed -E 's/.*image:[[:space:]]*"?([^"[:space:]]+)"?.*/\1/' | sort -u)
IMAGES="$IMAGES
ghcr.io/stefanprodan/podinfo:6.7.1"

echo "Images:"; echo "$IMAGES" | sed 's/^/  /'
# Docker Desktop's containerd image store keeps multi-platform indexes; `kind load docker-image`
# then fails with "content digest not found". Saving one platform and loading the archive works.
ARCH=$(uname -m); case "$ARCH" in arm64|aarch64) PLATFORM=linux/arm64;; *) PLATFORM=linux/amd64;; esac
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
FAILED=""
for img in $IMAGES; do
  tar="$TMP/$(echo "$img" | tr '/:' '__').tar"
  if docker pull --platform "$PLATFORM" "$img" >/dev/null \
     && docker save --platform "$PLATFORM" "$img" -o "$tar" 2>/dev/null \
     && kind load image-archive --name "$CLUSTER" "$tar" >/dev/null 2>&1; then
    echo "  loaded  $img"
  else
    echo "  skipped $img (Docker Desktop could not export a single-platform archive; the node will pull it)"
    FAILED="$FAILED $img"
  fi
done
[ -n "$FAILED" ] && echo "Not preloaded:$FAILED. If the node cannot pull (corporate TLS), run scripts/trust-corporate-ca.sh first." || true
echo "Preload done for cluster '$CLUSTER'."
