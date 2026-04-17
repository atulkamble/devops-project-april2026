#!/usr/bin/env bash
# ============================================================
# setup-monitoring.sh — Deploy Prometheus + Grafana on EKS
# ============================================================
set -euo pipefail

NAMESPACE="monitoring"
RELEASE_NAME="prometheus"
CHART_REPO="prometheus-community"
CHART_URL="https://prometheus-community.github.io/helm-charts"
VALUES_FILE="monitoring/prometheus-values.yaml"

echo "==> Checking prerequisites..."
command -v helm >/dev/null 2>&1 || { echo "ERROR: helm not found. Install with: curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash"; exit 1; }
command -v kubectl >/dev/null 2>&1 || { echo "ERROR: kubectl not found"; exit 1; }

echo "==> Adding Helm repo: ${CHART_REPO}..."
helm repo add "${CHART_REPO}" "${CHART_URL}" 2>/dev/null || true
helm repo update

echo "==> Creating namespace: ${NAMESPACE}..."
kubectl create namespace "${NAMESPACE}" 2>/dev/null || true

echo "==> Installing kube-prometheus-stack..."
helm upgrade --install "${RELEASE_NAME}" \
  "${CHART_REPO}/kube-prometheus-stack" \
  --namespace "${NAMESPACE}" \
  --values "${VALUES_FILE}" \
  --wait --timeout 10m

echo "==> Applying alerting rules..."
kubectl apply -f monitoring/alerting-rules.yaml

echo "==> Importing Grafana dashboards..."
for dashboard in monitoring/grafana-dashboards/*.json; do
  name=$(basename "${dashboard}" .json)
  kubectl create configmap "grafana-dashboard-${name}" \
    --from-file="${dashboard}" \
    -n "${NAMESPACE}" \
    --dry-run=client -o yaml | kubectl apply -f -
  kubectl label configmap "grafana-dashboard-${name}" \
    grafana_dashboard=1 \
    -n "${NAMESPACE}" --overwrite
done

echo ""
echo "========================================="
echo "Monitoring stack deployed!"
echo ""
echo "Port-forward Grafana:"
echo "  kubectl port-forward svc/${RELEASE_NAME}-grafana 3000:80 -n ${NAMESPACE}"
echo ""
echo "Port-forward Prometheus:"
echo "  kubectl port-forward svc/${RELEASE_NAME}-kube-prometheus-prometheus 9090:9090 -n ${NAMESPACE}"
echo "========================================="
