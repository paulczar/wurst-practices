#!/usr/bin/env bash
set -euo pipefail
set -o pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${ROOT}/reports"
mkdir -p "${OUT_DIR}"
KL="${KUBE_LINTER:-kube-linter}"
if ! command -v "${KL}" >/dev/null 2>&1; then
  echo "kube-linter not found (KUBE_LINTER=${KL}). Set KUBE_LINTER if the binary is installed elsewhere." >&2
  echo "Install with Homebrew or Linuxbrew: brew install kube-linter" >&2
  echo "For other install methods, see https://github.com/stackrox/kube-linter" >&2
  exit 1
fi
"${KL}" lint "${ROOT}/manifests" --config "${ROOT}/kube-linter.yaml" | tee "${OUT_DIR}/kube-linter.txt"
echo "Wrote ${OUT_DIR}/kube-linter.txt"
