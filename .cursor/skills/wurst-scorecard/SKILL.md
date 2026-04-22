---
name: wurst-scorecard
description: Refreshes all three tool scorecards (kube-linter, Popeye, DVO) against the current BEST_PRACTICES.md and writes the tool coverage leaderboard in README.md. Use when asked to rebuild all scorecards, refresh tool coverage, update the leaderboard, or when BEST_PRACTICES.md has been changed and the scorecards need to catch up.
---

# wurst-scorecard

Rebuilds every tool scorecard so all three share the same `BEST_PRACTICES.md` denominator, then writes a unified leaderboard into `README.md`.

---

## Steps

### 1. Refresh each scorecard (in order)

Run each individual skill. Prerequisites differ per tool:

| Skill | Prerequisite |
|-------|-------------|
| `wurst-scorecard-kube-linter` | None — static analysis only |
| `wurst-scorecard-popeye` | Live cluster + `make apply` run first |
| `wurst-scorecard-dvo` | OpenShift cluster with DVO deployed |

If a tool is unavailable, skip its skill and mark the scorecard as **stale** in the leaderboard (the script detects mismatched totals automatically).

### 2. Detect stale scorecards

```bash
python3 .cursor/skills/wurst-scorecard/scripts/extract-scores.py
```

If the `⚠ STALE` warning appears, the stale scorecard(s) must be re-run before the leaderboard is meaningful. The script prints a ready-to-use table stub when all totals match.

### 3. Write the leaderboard in README.md

Replace the `## Tool coverage leaderboard` section in `README.md` using this template (fill in values from the script output):

```markdown
## Tool coverage leaderboard

> Evaluated: {{DATE}} · denominator: {{TOTAL}} practices in `BEST_PRACTICES.md`

| Tool | Practices covered | Score | Model | Best used for |
|------|------------------|-------|-------|---------------|
| [kube-linter](scorecards/kube-linter.md) | {{KL_YES}} / {{TOTAL}} | **{{KL_PCT}}%** ({{KL_PCT_NS}}% excl. Style) | Static (YAML) | Pre-deploy CI gate |
| [Popeye](scorecards/popeye.md) | {{POP_YES}} (+ {{POP_PARTIAL}} partial) / {{TOTAL}} | **{{POP_PCT}}%** ({{POP_PCT_NS}}% excl. Style) | Batch (live cluster) | Post-deploy cluster audit |
| [DVO](scorecards/dvo.md) | {{DVO_YES}} (+ {{DVO_PARTIAL}} partial) / {{TOTAL}} | **{{DVO_PCT}}%** | Continuous (operator) | Always-on Prometheus alerting |

> `Yes` only — partial checks are noted but not counted in the score.
> Tools are complementary: run kube-linter pre-deploy, Popeye post-deploy, DVO continuously.
```

Also update the three scorecard lines in the `### References` table at the top of `README.md` so their percentage annotations stay in sync.

### 4. Verify

Re-run the script and confirm no `⚠ STALE` warning appears and the leaderboard percentages match the individual scorecard summaries.

---

## When BEST_PRACTICES.md changes

Any time a practice is added or removed from `BEST_PRACTICES.md`:

1. Run this skill (it will detect the mismatch and guide which scorecards are stale).
2. All three individual scorecard skills must add a row for every new practice.
3. Re-run this skill to regenerate the leaderboard once all totals agree.

---

## Notes

- Scores count `Yes` rows only. `Partial` rows are surfaced in the "practices covered" cell but excluded from the percentage — consistent with how each individual scorecard calculates its own score.
- The script reads `scorecards/kube-linter.md`, `scorecards/popeye.md`, and `scorecards/dvo.md` from the repo root. Run it from the repo root.
- If a scorecard file is missing entirely, the script prints `ERROR` for that tool and the leaderboard cell shows `—`.
