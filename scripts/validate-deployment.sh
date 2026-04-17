#!/usr/bin/env bash
# ============================================================
# validate-deployment.sh — Post-deploy health checks
# ============================================================
set -euo pipefail

NAMESPACE="${1:-production}"
DEPLOYMENT="devops-app"
SERVICE="devops-app-service"
TIMEOUT=120

echo "==> Validating deployment in namespace: ${NAMESPACE}"

# ---- Check deployment rollout ----
echo "--- Checking rollout status..."
kubectl rollout status "deployment/${DEPLOYMENT}" \
  -n "${NAMESPACE}" --timeout="${TIMEOUT}s"
echo "    Rollout: OK"

# ---- Check pod status ----
echo "--- Checking pods..."
READY=$(kubectl get pods -n "${NAMESPACE}" -l app="${DEPLOYMENT}" \
  -o jsonpath='{range .items[*]}{.status.containerStatuses[0].ready}{"\n"}{end}' | grep -c true)
TOTAL=$(kubectl get pods -n "${NAMESPACE}" -l app="${DEPLOYMENT}" --no-headers | wc -l | tr -d ' ')

if [ "${READY}" -lt "${TOTAL}" ]; then
  echo "    WARNING: Only ${READY}/${TOTAL} pods are ready"
else
  echo "    Pods: ${READY}/${TOTAL} ready"
fi

# ---- Health endpoint check ----
echo "--- Checking health endpoint..."
LB_HOST=$(kubectl get svc "${SERVICE}" -n "${NAMESPACE}" \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "")

if [ -n "${LB_HOST}" ]; then
  for i in $(seq 1 10); do
    STATUS=$(curl -s -o /dev/null -w "%{http_code}" "http://${LB_HOST}/health" 2>/dev/null || echo "000")
    if [ "${STATUS}" = "200" ]; then
      echo "    Health check: PASSED (HTTP 200)"
      break
    fi
    echo "    Attempt ${i}/10 — HTTP ${STATUS}, retrying in 5s..."
    sleep 5
  done
  if [ "${STATUS}" != "200" ]; then
    echo "    Health check: FAILED"
    exit 1
  fi
else
  echo "    No LoadBalancer hostname found — skipping HTTP check"
fi

# ---- Resource summary ----
echo ""
echo "==> Deployment summary:"
kubectl get deployment "${DEPLOYMENT}" -n "${NAMESPACE}" -o wide
echo ""
kubectl get pods -n "${NAMESPACE}" -l app="${DEPLOYMENT}" -o wide
echo ""
echo "==> Validation COMPLETE"
