#!/usr/bin/env bash
# Usage: fetch-metrics.sh
# Fetches DVO Prometheus metrics from the running operator pod and prints
# a summary of unique check names and their total violation counts.
set -euo pipefail

NS="deployment-validation-operator"
DEPLOY="deployment/deployment-validation-operator"
PORT=8383

if ! kubectl get "${DEPLOY}" -n "${NS}" &>/dev/null; then
  echo "DVO not found in namespace ${NS}." >&2
  echo "Run 'make dvo' to deploy it, or ensure you are connected to an OpenShift cluster." >&2
  exit 1
fi

RAW=$(kubectl exec -n "${NS}" "${DEPLOY}" -- curl -s "http://localhost:${PORT}/metrics" 2>/dev/null)

echo "=== DVO CHECK NAMES AND VIOLATION COUNTS ==="
echo "${RAW}" \
  | grep '^deployment_validation_operator_[a-z]' \
  | grep -v '^#' \
  | sed 's/{.*//' \
  | sort \
  | uniq -c \
  | sort -rn \
  | awk '{printf "%-60s %s violations\n", $2, $1}'

echo ""
echo "=== UNIQUE CHECKS ==="
echo "${RAW}" \
  | grep '^deployment_validation_operator_[a-z]' \
  | grep -v '^#' \
  | sed 's/{.*//' \
  | sort -u

echo ""
echo "=== CHECK DESCRIPTIONS ==="
echo "${RAW}" \
  | grep '^# HELP deployment_validation_operator_[a-z]' \
  | sed 's/# HELP //'
