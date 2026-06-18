#!/usr/bin/env bash
# Install the Kubernetes Gateway API CRDs and apply the GatewayClass + Gateways + a sample
# HTTPRoute. Kong Ingress Controller is 100% Gateway API conformant, so this is the modern
# way to express routing (replaces the older Ingress resource).
set -euo pipefail
cd "$(dirname "$0")/.."

GWAPI_VERSION="${GWAPI_VERSION:-v1.2.0}"

echo "==> Installing Gateway API CRDs (${GWAPI_VERSION})"
kubectl apply -f "https://github.com/kubernetes-sigs/gateway-api/releases/download/${GWAPI_VERSION}/standard-install.yaml"

echo "==> Applying GatewayClass, external/internal Gateways, and a sample HTTPRoute"
kubectl apply -f k8s/gateway-api.yaml

echo "==> Gateways"
kubectl get gateway -A
echo "==> Done. External Gateway address:"
kubectl get gateway kong-external -n kong -o jsonpath='{.status.addresses[0].value}{"\n"}' 2>/dev/null || true
