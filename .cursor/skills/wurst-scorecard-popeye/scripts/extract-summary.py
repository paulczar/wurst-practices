#!/usr/bin/env python3
"""
Usage: python3 extract-summary.py [path/to/popeye-*.json]
       (defaults to the newest popeye-*.json in reports/)

Outputs a structured text summary ready for the agent to read when writing
popeye-scorecard.md. Sections are delimited by === SECTION === markers.
"""
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

LEVELS = {0: "ok", 1: "info", 2: "warn", 3: "error"}

# POP code catalogue: code -> (short description, best practice category)
POP_CATALOGUE = {
    "POP-100": ("Untagged image in use",                      "Image hygiene"),
    "POP-101": ("Image tagged 'latest'",                      "Image hygiene"),
    "POP-102": ("No probes defined",                          "Workload reliability"),
    "POP-105": ("Liveness uses port number; prefer named",    "Workload reliability (Style)"),
    "POP-106": ("No resource requests/limits defined",        "Resource management"),
    "POP-107": ("No resource limits defined",                 "Resource management"),
    "POP-108": ("Unnamed port",                               "Workload reliability (Style)"),
    "POP-203": ("Pod waiting / CreateContainerError",         "Runtime health"),
    "POP-204": ("Pod not ready",                              "Runtime health"),
    "POP-206": ("No PodDisruptionBudget",                     "Workload reliability"),
    "POP-207": ("Pod in unhappy phase (Pending/Failed)",      "Runtime health"),
    "POP-208": ("Unmanaged pod; use a controller",            "Workload reliability"),
    "POP-300": ("Uses default ServiceAccount",                "RBAC and service accounts"),
    "POP-302": ("Pod may run as root",                        "Pod security context"),
    "POP-306": ("Container may run as root",                  "Pod security context"),
    "POP-400": ("Unused resource reference",                  "Operations"),
    "POP-501": ("Unhealthy deployment (desired > available)", "Runtime health"),
    "POP-507": ("References non-existent ServiceAccount",     "RBAC and service accounts"),
    "POP-508": ("No pods match controller selector",          "Runtime health"),
    "POP-604": ("HPA may exhaust cluster CPU",                "Resource management"),
    "POP-605": ("HPA may exhaust cluster memory",             "Resource management"),
    "POP-708": ("No node metrics available",                  "Operations"),
    "POP-1000": ("Available volume detected",                 "Storage"),
    "POP-1003": ("Pending PVC",                               "Storage"),
    "POP-1102": ("Service uses port number; prefer named",    "Workload reliability (Style)"),
    "POP-1103": ("LoadBalancer type — may be expensive",      "Network security"),
    "POP-1104": ("NodePort type detected",                    "Network security"),
    "POP-1107": ("LoadBalancer externalTrafficPolicy=Cluster","Network security"),
    "POP-1109": ("Single endpoint on service",                "Workload reliability"),
    "POP-1120": ("Unhealthy ReplicaSet (desired > ready)",    "Runtime health"),
    "POP-1204": ("Pod ingress not secured by NetworkPolicy",  "Network security"),
    "POP-1300": ("ClusterRoleBinding references missing SA",  "RBAC and service accounts"),
}


def find_report(path_arg):
    if path_arg:
        p = Path(path_arg)
        if not p.exists():
            sys.exit(f"File not found: {p}\nRun 'make popeye' first.")
        return p
    candidates = sorted(Path("reports").glob("popeye-*.json"), key=lambda p: p.stat().st_mtime)
    if not candidates:
        sys.exit("No popeye-*.json found in reports/. Run 'make popeye' first.")
    return candidates[-1]


def main():
    report_path = find_report(sys.argv[1] if len(sys.argv) > 1 else None)
    with open(report_path) as f:
        raw = json.load(f)

    cluster_name = raw.get("ClusterName", "unknown")
    context_name = raw.get("ContextName", "unknown")
    report = raw["popeye"]
    report_time = report.get("report_time", "unknown")
    overall_score = report.get("score", "?")
    overall_grade = report.get("grade", "?")

    # Aggregate totals
    total = Counter()
    section_rows = []
    pop_counts = Counter()
    pop_levels = {}  # code -> highest level seen

    for s in report.get("sections", []):
        linter = s.get("linter", "?")
        t = s.get("tally", {})
        ok = t.get("ok", 0)
        info = t.get("info", 0)
        warn = t.get("warning", 0)
        err = t.get("error", 0)
        score = t.get("score", 100)
        total["ok"] += ok
        total["info"] += info
        total["warn"] += warn
        total["error"] += err

        if info + warn + err > 0:
            section_rows.append((linter, score, ok, info, warn, err))

        for resource, issues in s.get("issues", {}).items():
            for issue in issues:
                lvl = issue.get("level", 0)
                if lvl > 0:
                    msg = issue.get("message", "")
                    m = re.search(r"\[POP-(\d+)\]", msg)
                    if m:
                        code = f"POP-{m.group(1)}"
                        pop_counts[code] += 1
                        pop_levels[code] = max(pop_levels.get(code, 0), lvl)

    total_resources = sum(total.values())

    # Print
    print("=== HEADER ===")
    print(f"report_file:   {report_path.name}")
    print(f"report_time:   {report_time}")
    print(f"cluster:       {cluster_name}")
    print(f"context:       {context_name}")
    print(f"overall_score: {overall_score}/100")
    print(f"overall_grade: {overall_grade}")

    print("\n=== TOTALS ===")
    print(f"total_resources: {total_resources}")
    print(f"ok:      {total['ok']}")
    print(f"info:    {total['info']}")
    print(f"warn:    {total['warn']}")
    print(f"error:   {total['error']}")
    findings = total["info"] + total["warn"] + total["error"]
    print(f"findings (info+warn+err): {findings}")

    print("\n=== SECTIONS WITH FINDINGS (score < 100 or has info/warn/err) ===")
    print(f"{'Resource type':<30} {'Score':>5}  {'OK':>5}  {'Info':>4}  {'Warn':>4}  {'Err':>4}")
    print("-" * 60)
    for linter, score, ok, info, warn, err in sorted(section_rows, key=lambda r: r[1]):
        print(f"{linter:<30} {score:>5}  {ok:>5}  {info:>4}  {warn:>4}  {err:>4}")

    print("\n=== POP CODE COUNTS ===")
    print(f"{'Code':<12} {'Level':<6} {'Hits':>4}  {'Description':<45} {'Best practice category'}")
    print("-" * 110)
    for code, count in sorted(pop_counts.items(), key=lambda x: -x[1]):
        lvl_name = LEVELS.get(pop_levels.get(code, 0), "?")
        desc, bp = POP_CATALOGUE.get(code, ("(unknown)", "—"))
        print(f"{code:<12} {lvl_name:<6} {count:>4}  {desc:<45} {bp}")

    unseen = {c: v for c, v in POP_CATALOGUE.items() if c not in pop_counts}
    if unseen:
        print("\n=== POP CODES IN CATALOGUE BUT NOT IN THIS REPORT ===")
        for code, (desc, bp) in sorted(unseen.items()):
            print(f"{code:<12}  {desc:<45} {bp}")


if __name__ == "__main__":
    main()
