#!/usr/bin/env bash
# Rolling restart of a Kong deployment on Kubernetes with zero proxy downtime.
# Data planes restart one pod at a time behind the Service; traffic keeps flowing.
# Usage: ./rolling-restart.sh [kong-dp-external|kong-dp-internal|kong-cp]
set -euo pipefail

NS="${KONG_NS:-kong}"
RELEASE="${1:-kong-dp-external}"

echo "==> Rolling restart of ${RELEASE} in namespace ${NS}"
kubectl -n "$NS" rollout restart deploy -l "app.kubernetes.io/instance=${RELEASE}"

echo "==> Waiting for rollout to complete"
kubectl -n "$NS" rollout status deploy -l "app.kubernetes.io/instance=${RELEASE}" --timeout=300s

echo "==> Pods"
kubectl -n "$NS" get pods -l "app.kubernetes.io/instance=${RELEASE}"
echo "==> Done. Data planes drain connections gracefully (KONG_NGINX_DAEMON off + preStop sleep)."
