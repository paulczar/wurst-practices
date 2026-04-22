#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${ROOT}/reports"
SPINACH="${ROOT}/spinach.yaml"
mkdir -p "${OUT_DIR}"
if ! command -v popeye >/dev/null 2>&1; then
  echo "popeye not found in PATH." >&2
  echo "Install with Homebrew or Linuxbrew: brew install derailed/popeye/popeye" >&2
  echo "For other install methods, see https://github.com/derailed/popeye" >&2
  exit 1
fi
if [[ ! -f "${SPINACH}" ]]; then
  echo "Missing spinach config: ${SPINACH}" >&2
  exit 1
fi
TS="$(date +%Y%m%d-%H%M%S)"
echo "Scanning all namespaces (exclusions in ${SPINACH}) ..."
# --force-exit-zero: popeye exits 1 when the report has errors; this repo expects many findings.
popeye -A -f "${SPINACH}" --force-exit-zero -o json > "${OUT_DIR}/popeye-${TS}-all-namespaces.json"
popeye -A -f "${SPINACH}" --force-exit-zero -o html > "${OUT_DIR}/popeye-${TS}-all-namespaces.html"
echo "Wrote ${OUT_DIR}/popeye-${TS}-all-namespaces.json|.html"
