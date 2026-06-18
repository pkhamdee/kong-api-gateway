#!/usr/bin/env bash
# Install Kong on Kubernetes in HYBRID mode: one control plane (Admin API + KIC, talks to
# Postgres) and two data planes (external + internal). Run against your NKP cluster.
# Requires: kubectl, helm, and an HA Postgres (apply k8s/01-postgres-cnpg.yaml first).
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> Adding the Kong Helm repo"
helm repo add kong https://charts.konghq.com
helm repo update

echo "==> Namespaces"
kubectl apply -f k8s/00-namespaces.yaml

echo "==> Generating the hybrid clustering certificate (CP<->DP mTLS), if absent"
if ! kubectl -n kong get secret kong-cluster-cert >/dev/null 2>&1; then
  openssl req -new -x509 -nodes -newkey ec:<(openssl ecparam -name secp384r1) \
    -keyout /tmp/tls.key -out /tmp/tls.crt -days 1095 -subj "/CN=kong_clustering"
  kubectl -n kong create secret tls kong-cluster-cert --cert=/tmp/tls.crt --key=/tmp/tls.key
  rm -f /tmp/tls.key /tmp/tls.crt
fi

echo "==> Installing the control plane (Admin API, KIC, Postgres-backed)"
helm upgrade --install kong-cp kong/kong -n kong \
  --values k8s/helm-values-control-plane.yaml --wait

echo "==> Installing the EXTERNAL data plane (public traffic)"
helm upgrade --install kong-dp-external kong/kong -n kong \
  --values k8s/helm-values-dp-external.yaml --wait

echo "==> Installing the INTERNAL data plane (cluster-internal traffic)"
helm upgrade --install kong-dp-internal kong/kong -n kong \
  --values k8s/helm-values-dp-internal.yaml --wait

echo "==> Pods"
kubectl -n kong get pods -o wide
echo "==> Done. Port-forward the Admin API for the setup scripts:"
echo "    kubectl -n kong port-forward svc/kong-cp-kong-admin 8001:8001"
