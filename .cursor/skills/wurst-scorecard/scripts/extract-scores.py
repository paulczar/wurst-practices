#!/usr/bin/env python3
"""
Extract coverage numbers from all three scorecard files and print a
structured summary suitable for pasting into the README leaderboard.

Usage:
    python3 .cursor/skills/wurst-scorecard/scripts/extract-scores.py

Expected scorecard layout (first table in the Coverage summary section):
    | Best practices in scope | N |
    | Detectable by <tool>    | N |
    | Partially detectable    | N |   (optional)
    | Not detectable          | N |
    | **Coverage score**      | **X%** (Y% excluding Style-level practices) |
"""

import re
import sys
from pathlib import Path

SCORECARDS = {
    "kube-linter": Path("scorecards/kube-linter.md"),
    "popeye":      Path("scorecards/popeye.md"),
    "dvo":         Path("scorecards/dvo.md"),
}

EVALUATED_RE = re.compile(r"\*\*Evaluated:\*\*\s+(\S+)")
TOTAL_RE      = re.compile(r"\|\s*Best practices in scope\s*\|\s*(\d+)\s*\|")
YES_RE        = re.compile(r"\|\s*Detectable by \S+\s*\|\s*(\d+)\s*\|")
PARTIAL_RE    = re.compile(r"\|\s*Partially detectable\s*\|\s*(\d+)\s*\|")
SCORE_RE      = re.compile(r"\*\*Coverage score\*\*\s*\|\s*\*\*(\d+)%\*\*(?:\s*\((\d+)% excluding Style[^)]*\))?")


def parse(path: Path) -> dict:
    if not path.exists():
        return {"error": f"{path} not found"}
    text = path.read_text()

    evaluated = (EVALUATED_RE.search(text) or type("", (), {"group": lambda s, n: "unknown"})()).group(1)
    total   = int(m.group(1)) if (m := TOTAL_RE.search(text)) else None
    yes     = int(m.group(1)) if (m := YES_RE.search(text)) else None
    partial = int(m.group(1)) if (m := PARTIAL_RE.search(text)) else 0
    score_m = SCORE_RE.search(text)
    score   = int(score_m.group(1)) if score_m else None
    score_no_style = int(score_m.group(2)) if (score_m and score_m.group(2)) else score

    return {
        "evaluated":      evaluated,
        "total":          total,
        "yes":            yes,
        "partial":        partial,
        "score":          score,
        "score_no_style": score_no_style,
    }


def main():
    results = {name: parse(path) for name, path in SCORECARDS.items()}

    # Check that all totals agree
    totals = {r["total"] for r in results.values() if "error" not in r and r["total"] is not None}
    stale  = len(totals) > 1

    print("=== COVERAGE SCORES ===\n")
    for name, r in results.items():
        if "error" in r:
            print(f"  {name:<14}  ERROR: {r['error']}")
            continue
        partial_note = f"  partial={r['partial']}" if r["partial"] else ""
        print(
            f"  {name:<14}  score={r['score']}%  "
            f"(excl-style={r['score_no_style']}%)  "
            f"total={r['total']}  yes={r['yes']}{partial_note}  "
            f"evaluated={r['evaluated']}"
        )

    if stale:
        print(
            "\n⚠  STALE: scorecards have different 'Best practices in scope' values:",
            sorted(totals),
        )
        print("   Re-run the stale scorecard skill(s) before updating the leaderboard.\n")

    print("\n=== README LEADERBOARD TABLE ===\n")
    # Use the highest total as the authoritative denominator (most up-to-date)
    total = max(totals) if totals else "?"

    rows = []
    for name, path in SCORECARDS.items():
        r = results[name]
        if "error" in r:
            rows.append(f"| [{name}]({path}) | — | — | — | scorecard missing |")
            continue
        stale_flag = " ⚠ stale" if r["total"] != total else ""
        partial_note = f" (+ {r['partial']} partial)" if r["partial"] else ""
        rows.append(
            f"| [{name}]({path}) | "
            f"{r['yes']}{partial_note} / {r['total']}{stale_flag} | "
            f"**{r['score']}%** | "
            f"... | "
            f"... |"
        )

    print("| Tool | Practices covered | Score | Model | Best used for |")
    print("|------|------------------|-------|-------|---------------|")
    for row in rows:
        print(row)

    print()


if __name__ == "__main__":
    main()
