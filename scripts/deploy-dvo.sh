#!/usr/bin/env bash
# Deploy the Deployment Validation Operator (DVO) via OLM so Red Hat Insights
# can surface Deployment Validation findings against the lab workloads.
#
# Requires:
#   - An OpenShift cluster (OLM + OperatorHub must be available)
#   - cluster-admin or at least namespace-admin + OLM Subscription rights
#   - oc or kubectl with an active session
#
# The script is idempotent: re-running it is safe.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# ── 1. Detect OpenShift ────────────────────────────────────────────────────
# config.openshift.io/ClusterVersion is only present on OpenShift clusters.
CMD="kubectl"
if command -v oc >/dev/null 2>&1 && oc whoami &>/dev/null; then
  CMD="oc"
fi

if ! "${CMD}" get clusterversion version --ignore-not-found 2>/dev/null \
     | grep -q version; then
  echo "──────────────────────────────────────────────────────────"
  echo "  Not an OpenShift cluster."
  echo "  DVO requires OLM and OperatorHub, which ship with"
  echo "  OpenShift 4.x. This test is not applicable here."
  echo "──────────────────────────────────────────────────────────"
  exit 0
fi

OCP_VERSION=$("${CMD}" get clusterversion version \
  -o jsonpath='{.status.desired.version}' 2>/dev/null || echo "unknown")
echo "OpenShift ${OCP_VERSION} detected. Deploying DVO …"

# ── 2. Resolve catalog source ──────────────────────────────────────────────
# DVO ships in community-operators on OperatorHub. On some clusters the
# CatalogSource may be named differently; override with DVO_CATALOG_SOURCE.
DVO_CATALOG_SOURCE="${DVO_CATALOG_SOURCE:-community-operators}"
DVO_CHANNEL="${DVO_CHANNEL:-alpha}"
DVO_NAMESPACE="${DVO_NAMESPACE:-deployment-validation-operator}"

if ! "${CMD}" get catalogsource "${DVO_CATALOG_SOURCE}" \
       -n openshift-marketplace &>/dev/null; then
  echo "ERROR: CatalogSource '${DVO_CATALOG_SOURCE}' not found in openshift-marketplace."
  echo "       Set DVO_CATALOG_SOURCE=<name> to override."
  echo "       Available sources:"
  "${CMD}" get catalogsource -n openshift-marketplace \
    -o custom-columns='NAME:.metadata.name' --no-headers 2>/dev/null || true
  exit 1
fi

# ── 3. Apply Namespace, OperatorGroup, Subscription ───────────────────────
"${CMD}" apply -f - <<EOF
apiVersion: v1
kind: Namespace
metadata:
  labels:
    app.kubernetes.io/name: deployment-validation-operator
  name: ${DVO_NAMESPACE}
---
apiVersion: operators.coreos.com/v1
kind: OperatorGroup
metadata:
  name: deployment-validation-operator
  namespace: ${DVO_NAMESPACE}
spec: {}
---
apiVersion: operators.coreos.com/v1alpha1
kind: Subscription
metadata:
  name: deployment-validation-operator
  namespace: ${DVO_NAMESPACE}
spec:
  channel: ${DVO_CHANNEL}
  installPlanApproval: Automatic
  name: deployment-validation-operator
  source: ${DVO_CATALOG_SOURCE}
  sourceNamespace: openshift-marketplace
EOF

# ── 4. Wait for the CSV to succeed ────────────────────────────────────────
echo "Waiting for DVO ClusterServiceVersion to reach Succeeded …"
TIMEOUT=120
ELAPSED=0
until "${CMD}" get csv -n "${DVO_NAMESPACE}" \
      -o jsonpath='{.items[?(@.spec.displayName=="Deployment Validation Operator")].status.phase}' \
      2>/dev/null | grep -q Succeeded; do
  if [[ ${ELAPSED} -ge ${TIMEOUT} ]]; then
    echo "WARN: Timed out waiting for DVO CSV. Check with:"
    echo "      ${CMD} get csv -n ${DVO_NAMESPACE}"
    break
  fi
  sleep 5
  ELAPSED=$((ELAPSED + 5))
  echo "  … ${ELAPSED}s elapsed"
done

echo ""
echo "────────────────────────────────────────────────────────────────────"
echo "  DVO deployed to namespace: ${DVO_NAMESPACE}"
echo ""
echo "  DVO watches all namespaces and exposes findings as Prometheus"
echo "  metrics. If this cluster is connected to Red Hat Hybrid Cloud"
echo "  Console, Insights will surface Deployment Validation findings"
echo "  automatically within ~24 h."
echo ""
echo "  To check findings locally:"
echo "    ${CMD} get deploymentvalidation -A   # if DVO CRDs are installed"
echo "    ${CMD} get events -n ${DVO_NAMESPACE}"
echo ""
echo "  Override defaults with environment variables:"
echo "    DVO_CATALOG_SOURCE  (default: community-operators)"
echo "    DVO_CHANNEL         (default: alpha)"
echo "    DVO_NAMESPACE       (default: deployment-validation-operator)"
echo "────────────────────────────────────────────────────────────────────"
