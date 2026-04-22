#!/usr/bin/env bash
# Usage: count-checks.sh [path/to/kube-linter.txt]
# Outputs: check_name<TAB>count lines, sorted descending by count.
set -euo pipefail

INPUT="${1:-reports/kube-linter.txt}"

if [[ ! -f "${INPUT}" ]]; then
  echo "File not found: ${INPUT}" >&2
  echo "Run 'make lint' first to generate it." >&2
  exit 1
fi

grep -oE '\(check: [^,]+' "${INPUT}" \
  | sed 's/(check: //' \
  | sort \
  | uniq -c \
  | sort -rn \
  | awk '{print $2 "\t" $1}'
