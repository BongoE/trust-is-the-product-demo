#!/usr/bin/env bash
# Port-forward Prometheus and run the four verification queries.
set -euo pipefail
cd "$(dirname "$0")/.."
kubectl config use-context kind-trust-demo >/dev/null

kubectl -n monitoring port-forward svc/kps-kube-prometheus-stack-prometheus 9090:9090 >/dev/null 2>&1 &
PF=$!
trap 'kill $PF 2>/dev/null || true' EXIT
for i in $(seq 1 20); do
  curl -sf http://localhost:9090/-/ready >/dev/null && break
  sleep 0.5
done

query() {
  local label="$1" q="$2"
  local v
  v=$(curl -sG http://localhost:9090/api/v1/query --data-urlencode "query=$q" \
      | sed -n 's/.*"value":\[[0-9.]*,"\([^"]*\)"\].*/\1/p' | head -1)
  printf "%-36s %s\n" "$label" "${v:-<no data>}"
}

echo "Prometheus checks (namespace demo):"
query "OOMKilled containers"      'sum(kube_pod_container_status_last_terminated_reason{namespace="demo", reason="OOMKilled"}) or vector(0)'
query "Available replicas"        'kube_deployment_status_replicas_available{namespace="demo", deployment="podinfo"}'
query "Ready pods"                'sum(kube_pod_status_ready{namespace="demo", condition="true"}) or vector(0)'
query "Restarts, last 10m"        'sum(increase(kube_pod_container_status_restarts_total{namespace="demo"}[10m])) or vector(0)'
echo
echo "kubectl check (ready endpoints behind the Service):"
READY=$(kubectl -n demo get endpointslices -l kubernetes.io/service-name=podinfo -o jsonpath='{.items[*].endpoints[?(@.conditions.ready==true)].addresses[*]}')
printf "%-36s %s\n" "Ready endpoints" "${READY:-none}"
