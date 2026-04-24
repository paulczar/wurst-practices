#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NS=ocp-wp-popeye-obs

echo "Applying Popeye + Pushgateway + Prometheus + Grafana (namespace ${NS})…"
kubectl apply -k "${ROOT}/examples/popeye-prometheus-grafana"

GRAF_PASS="$(kubectl get secret grafana-admin -n "${NS}" -o jsonpath='{.data.admin-password}' | base64 -d)"

echo ""
echo "Grafana login (user is fixed to admin; password from Secret grafana-admin):"
echo "  User:     admin"
echo "  Password: ${GRAF_PASS}"
echo ""

ROUTE_HOST="$(kubectl get routes.route.openshift.io grafana -n "${NS}" -o jsonpath='{.spec.host}' 2>/dev/null || true)"
if [[ -n "${ROUTE_HOST}" ]]; then
  echo "Grafana URL (OpenShift Route, TLS edge):"
  echo "  https://${ROUTE_HOST}/"
  echo ""
fi

echo "Port-forwards (optional; separate terminals):"
echo "  kubectl -n ${NS} port-forward svc/grafana 3000:3000"
echo "  kubectl -n ${NS} port-forward svc/prometheus 9090:9090"
echo "Then open http://localhost:3000 for Grafana if not using the Route above."
