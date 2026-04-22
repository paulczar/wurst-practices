---
name: wurst-scorecard-popeye
description: Evaluates Popeye's coverage of BEST_PRACTICES.md — produces scorecards/popeye.md as a tool capability matrix (what % of best practices does Popeye have a check for?), not a cluster health report. Optionally runs a live scan to verify checks fire. Use when asked to score Popeye, assess tool coverage, or refresh scorecards/popeye.md.
---

# wurst-scorecard-popeye

The scorecard answers: **"For each best practice in `BEST_PRACTICES.md`, does Popeye have a check that can detect violations?"**

It is a **tool capability matrix**, not a cluster health report. Findings from the live cluster are evidence that a check exists — they are not the primary metric.

> **Requires a live cluster.** Skip step 1 for offline re-evaluation.

## Steps

**1. (Optional) Run a fresh scan**

```bash
make popeye
```

Writes `reports/popeye-TIMESTAMP-all-namespaces.json`. Skip if an existing report is recent enough.

**2. (Optional) Confirm which POP codes exist**

```bash
python3 .cursor/skills/wurst-scorecard-popeye/scripts/extract-summary.py
```

Use the POP CODE COUNTS section to confirm a check fired against the test subjects.
The counts themselves are not included in the scorecard.

**3. Write scorecards/popeye.md**

Use the template below. For each practice, answer: **does Popeye have a POP code for this?**

- `Yes` — a POP code exists; populate it
- `Partial` — Popeye covers some but not all aspects of the practice
- `No` — explain briefly why Popeye cannot check this

Update coverage counts in the summary when practices are added to `BEST_PRACTICES.md`.

---

## Scorecard template

````markdown
# Popeye — Best Practice Coverage Scorecard

> **Tool:** Popeye (derailed/popeye) · exclusions: `spinach.yaml`
> **Evaluated:** {{DATE}}
> **Test subjects:** `ocp-wp-*` namespaces on a live OpenShift cluster (used to verify checks fire)

## Coverage summary

| Metric | Value |
|--------|-------|
| Best practices in scope | {{TOTAL}} |
| Detectable by Popeye | {{COVERED}} |
| Partially detectable | {{PARTIAL}} |
| Not detectable | {{NOT_COVERED}} |
| **Coverage score** | **{{PCT}}%** ({{PCT_NO_STYLE}}% excluding Style-level practices) |

> Popeye is a **live cluster auditor** — it requires a kubeconfig and a running cluster.
> It excels at runtime health and operational hygiene that static analysis cannot see, but has limited security-specific checks.

---

## Coverage matrix

`Yes` = Popeye has a check for this practice.
`Partial` = Popeye covers part of the practice but not all aspects.
`No` = outside what Popeye can verify.

### Namespaces

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| Dedicated namespaces; avoid `default` for workloads | Medium | No | No Popeye check |
| ResourceQuota and LimitRange per namespace | High | No | No Popeye check |

### Workload reliability

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| At least three replicas | High | No | Checks availability, not minimum count |
| PodDisruptionBudget for every multi-replica workload | High | Yes | POP-206 |
| Pod anti-affinity / topology spread | Medium | No | No Popeye check |
| Node affinity rules | Medium | No | No Popeye check |
| Liveness and readiness probes with correct ports | High | Yes | POP-102 |
| Rolling update strategy | Medium | No | No Popeye check |
| Use controllers not bare pods | Medium | Yes | POP-208 |
| Named container ports | Low | Yes (Style) | POP-105, POP-108, POP-1102 |

### Resource management

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| CPU requests and memory limits | High | Yes | POP-106, POP-107 |
| HPA min/max replicas within cluster capacity | Medium | Yes | POP-604, POP-605 |

### Pod security context

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| Non-root users, read-only root FS, allowPrivilegeEscalation: false | High | Partial | POP-302, POP-306 (non-root only; read-only FS and allowPrivilegeEscalation not checked) |
| No privileged containers; no hostNetwork / hostPID / hostIPC | Critical | No | No Popeye check |
| Drop dangerous capabilities; avoid unsafe sysctls / proc mounts | High | No | No Popeye check |
| Never mount Docker socket or sensitive host paths | Critical | No | No Popeye check |

### RBAC and service accounts

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| Least-privilege RBAC; no cluster-admin bindings | Critical | No | No Popeye check |
| Dedicated ServiceAccounts per workload | Medium | Yes | POP-300, POP-507, POP-1300 |
| Scoped access; no wildcard verbs on sensitive resources | Critical | No | No Popeye check |

### Network security

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| NetworkPolicies default-deny with explicit allows | High | Yes | POP-1204 |
| Minimize exposure; justify NodePort / LoadBalancer | High | Yes | POP-1103, POP-1104, POP-1107 |

### Image hygiene

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| Immutable tags; not `latest` or untagged | High | Yes | POP-100, POP-101 |
| Scan images in CI/registry; block critical CVEs | High | No | Requires a registry or runtime scanner |

### Secrets and credentials

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| No long-lived cloud IAM keys in Secrets | Critical | No | Secret values not inspectable |
| Mount secrets as files; avoid plaintext values in env vars | High | No | Cannot distinguish credential-like env var values |

### OpenShift-specific

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| SCCs aligned to workload needs | Critical | No | No Popeye check |
| No user workloads on infra / control-plane nodes | High | No | No Popeye check |
| Enterprise identity (OAuth/OIDC); disable kubeadmin | Critical | No | Cluster-level configuration |

### Storage

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| Reclaim policies match intent; resolve Pending PVCs | Medium | Partial | POP-1003 (Pending PVCs only; reclaim policy intent not evaluated) |

### API hygiene

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| Use supported API versions; migrate off deprecated beta | High | No | No Popeye check |

### Cluster hygiene

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| Remove unused/orphaned resources | Low | Yes | POP-400 |

### Manifest conventions (Style)

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| YAML keys in alphabetical order | Style | No | No Popeye check |
| No privileged ports (< 1024) in containers | Style | No | No Popeye check |

---

## What Popeye cannot cover

| Gap | Reason |
|-----|--------|
{{GAP_ROWS}}

---

## What Popeye uniquely adds over kube-linter

Popeye sees the cluster at runtime, surfacing findings that no static analyzer can reach:

| POP code | Finding | Why kube-linter misses it |
|----------|---------|--------------------------|
| POP-501 | Unhealthy deployment (desired > available) | Replica availability is a runtime state |
| POP-508 | No pods match controller selector | Selector/label mismatch only visible post-deploy |
| POP-1120 | Unhealthy ReplicaSet (desired > ready) | Runtime state |
| POP-203/204/207 | Pod not ready / waiting / unhappy phase | Runtime pod status |
| POP-400 | Orphaned resources nothing references | Reference liveness requires the live object graph |
| POP-604/605 | HPA would exhaust cluster CPU/memory | Requires live node capacity data |

---

## Compared to kube-linter

Popeye covers {{PCT}}% of best practices vs kube-linter's 64%, but the two tools are **complementary, not competing**. kube-linter has deeper security coverage (RBAC, capabilities, privileged containers, sensitive mounts); Popeye has runtime health visibility that kube-linter fundamentally cannot provide. Run kube-linter as a pre-deploy CI gate; run Popeye as a post-deploy cluster audit.
````

---

## Notes

- Do not include per-resource scores, per-object violation counts, or cluster health summaries — those belong in a scan report, not a tool evaluation.
- Update coverage counts whenever practices are added to `BEST_PRACTICES.md`.
- If a new Popeye version introduces a check that covers a practice currently marked `No` or `Partial`, update that row.
- The `spinach.yaml` exclusions filter out platform namespaces. All POP codes are evaluated for capability regardless of whether they fired in the most recent scan.
