#!/usr/bin/env bash
# Back to the healthy deployment.
set -euo pipefail
cd "$(dirname "$0")/.."
kubectl config use-context kind-trust-demo >/dev/null
kubectl apply -f manifests/app-healthy.yaml
kubectl -n demo rollout status deploy/podinfo --timeout=120s
