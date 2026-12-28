#!/usr/bin/env bash
# Swap in the deployment with two faults. Then hand it to the agent.
set -euo pipefail
cd "$(dirname "$0")/.."
kubectl config use-context kind-trust-demo >/dev/null
kubectl apply -f manifests/app-broken.yaml
echo "Waiting 45s for the symptoms to appear..."
sleep 45
kubectl -n demo get deploy,pod,endpoints -o wide
echo
echo "Now ask your agent: Use the k8s-diagnose skill. The podinfo deployment in namespace demo is unhealthy. Find out why and propose a fix. Do not apply anything."
