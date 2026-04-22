#!/usr/bin/env bash
# Apply all lab manifests in a safe order. Requires cluster-admin for some objects (SCC, default ns, PV).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CMD="kubectl"
if command -v oc >/dev/null 2>&1; then
  if oc whoami &>/dev/null; then
    CMD="oc"
  fi
fi

apply_yaml_dir() {
  local dir="$1"
  echo "==> Applying YAML in ${dir}"
  shopt -s nullglob
  for f in "${ROOT}/${dir}"/*.yaml "${ROOT}/${dir}"/*.yml; do
    echo "    - $(basename "${f}")"
    "${CMD}" apply -f "${f}"
  done
  shopt -u nullglob
}

apply_yaml_dir "manifests/00-namespaces"
apply_yaml_dir "manifests/04-rbac-and-identity"
apply_yaml_dir "manifests/01-workload-reliability"
apply_yaml_dir "manifests/02-resource-management"
apply_yaml_dir "manifests/03-security-context"
apply_yaml_dir "manifests/05-network-security"
apply_yaml_dir "manifests/06-image-hygiene"
apply_yaml_dir "manifests/07-secrets-and-credentials"
apply_yaml_dir "manifests/09-storage"

echo "==> Applying OpenShift-specific YAML (SCC may fail without cluster-admin or on vanilla Kubernetes)"
shopt -s nullglob
for f in "${ROOT}/manifests/08-openshift-specific"/*.yaml "${ROOT}/manifests/08-openshift-specific"/*.yml; do
  base="$(basename "${f}")"
  echo "    - ${base}"
  if [[ "${base}" == "permissive-scc.yaml" ]]; then
    if ! "${CMD}" apply -f "${f}"; then
      echo "WARN: permissive-scc.yaml failed (permissions or not OpenShift)."
    fi
  else
    "${CMD}" apply -f "${f}"
  fi
done
shopt -u nullglob

echo "==> Applying 10-api-hygiene (partial)"
if [[ "${APPLY_DEPRECATED_INGRESS:-}" == "true" ]]; then
  echo "    - extensions-v1beta1-ingress.yaml (APPLY_DEPRECATED_INGRESS=true)"
  "${CMD}" apply -f "${ROOT}/manifests/10-api-hygiene/extensions-v1beta1-ingress.yaml"
else
  echo "    - Skipping extensions-v1beta1-ingress.yaml (set APPLY_DEPRECATED_INGRESS=true on very old clusters)"
fi
echo "    - default-namespace-deploy.yaml"
"${CMD}" apply -f "${ROOT}/manifests/10-api-hygiene/default-namespace-deploy.yaml"

echo "Done. Applied with: ${CMD}"
