#!/usr/bin/env bash
# Install monitoring on Kubernetes: kube-prometheus-stack (Prometheus + Grafana OSS +
# Alertmanager), a ServiceMonitor that scrapes Kong, and the official Kong Grafana dashboards.
# Locally, Prometheus + Grafana already run via docker compose, so this targets a cluster.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> Adding the prometheus-community Helm repo"
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

echo "==> Installing kube-prometheus-stack (Prometheus + Grafana OSS)"
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace \
  --values k8s/monitoring/kube-prometheus-stack-values.yaml --wait

echo "==> Applying the Kong ServiceMonitor"
kubectl apply -f k8s/monitoring/servicemonitor.yaml

echo "==> Done."
echo "Grafana dashboards 7424 (Kong) and 15662 (Kong Ingress Controller) auto-loaded."
echo "Grafana admin password:"
echo "  kubectl -n monitoring get secret monitoring-grafana -o jsonpath='{.data.admin-password}' | base64 -d; echo"
echo "Port-forward Grafana:  kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80"
