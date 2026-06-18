#!/usr/bin/env bash
# Scale a data plane horizontally to handle more proxy traffic. Data planes are stateless
# (they cache config from the control plane), so scaling is just changing the replica count.
# Usage: ./add-data-plane.sh <kong-dp-external|kong-dp-internal> <replicas>
set -euo pipefail

NS="${KONG_NS:-kong}"
RELEASE="${1:?usage: add-data-plane.sh <release> <replicas>}"
REPLICAS="${2:?usage: add-data-plane.sh <release> <replicas>}"

echo "==> Scaling ${RELEASE} to ${REPLICAS} replicas"
kubectl -n "$NS" scale deploy -l "app.kubernetes.io/instance=${RELEASE}" --replicas="$REPLICAS"
kubectl -n "$NS" rollout status deploy -l "app.kubernetes.io/instance=${RELEASE}" --timeout=300s

echo "==> Current data planes"
kubectl -n "$NS" get pods -l "app.kubernetes.io/instance=${RELEASE}" -o wide
echo "==> Tip: pair this with an HPA on CPU or requests/sec for autoscaling."
