---
name: wurst-scorecard-kube-linter
description: Evaluates kube-linter's coverage of BEST_PRACTICES.md — produces scorecards/kube-linter.md as a tool capability matrix (what % of best practices does kube-linter have a check for?), not a manifest quality report. Optionally runs the scan first to verify checks fire. Use when asked to score kube-linter, assess tool coverage, or refresh scorecards/kube-linter.md.
---

# wurst-scorecard-kube-linter

The scorecard answers: **"For each best practice in `BEST_PRACTICES.md`, does kube-linter have a check that can detect violations?"**

It is a **tool capability matrix**, not a scan report. Hit counts from test subjects are evidence that a check works — they are not the primary metric.

## Steps

**1. (Optional) Verify checks fire against test subjects**

```bash
make lint
```

Runs kube-linter against `manifests/` and writes `reports/kube-linter.txt`. Skip if the report is recent.

**2. (Optional) List which checks fired**

```bash
bash .cursor/skills/wurst-scorecard-kube-linter/scripts/count-checks.sh reports/kube-linter.txt
```

Use this to confirm a check exists and fired. The counts are not used in the scorecard itself.

**3. Write scorecards/kube-linter.md**

Use the template below. For each practice, answer: **does kube-linter have a check for this?**

- `Yes` — a built-in check exists; populate the check name(s)
- `No` — explain in one phrase why static analysis cannot detect this
- Update the coverage counts in the summary if practices have been added to `BEST_PRACTICES.md` since the last run

---

## Scorecard template

````markdown
# kube-linter — Best Practice Coverage Scorecard

> **Tool:** KubeLinter {{VERSION}} · config: `kube-linter.yaml` (all built-in checks enabled)
> **Evaluated:** {{DATE}}
> **Test subjects:** `manifests/` (deliberately bad examples — used to verify checks fire)

## Coverage summary

| Metric | Value |
|--------|-------|
| Best practices in scope | {{TOTAL}} |
| Detectable by kube-linter | {{COVERED}} |
| Not statically detectable | {{NOT_COVERED}} |
| **Coverage score** | **{{PCT}}%** ({{PCT_NO_STYLE}}% excluding Style-level practices) |

> kube-linter is a **static manifest analyzer** — it never connects to a cluster.
> It excels at pre-deploy gates but cannot observe runtime state, inspect Secret values, or verify cluster-level configuration.

---

## Coverage matrix

`Yes` = kube-linter has a check for this practice.
`No` = the practice is outside what static manifest analysis can verify.

### Namespaces

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| Dedicated namespaces; avoid `default` for workloads | Medium | Yes | `use-namespace` |
| ResourceQuota and LimitRange per namespace | High | No | Namespace-level policy objects — not enforced by pod-spec checks |

### Workload reliability

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| At least three replicas | High | Yes | `minimum-three-replicas` |
| PodDisruptionBudget for every multi-replica workload | High | No | No built-in PDB presence check |
| Pod anti-affinity / topology spread | Medium | Yes | `no-anti-affinity` |
| Node affinity rules | Medium | Yes | `no-node-affinity` |
| Liveness and readiness probes with correct ports | High | Yes | `no-liveness-probe`, `no-readiness-probe`, `liveness-port`, `readiness-port` |
| Rolling update strategy | Medium | Yes | `no-rolling-update-strategy` |
| Use controllers not bare pods | Medium | No | No check for unmanaged / naked Pods |
| Named container ports | Low | No | No named-ports check in current version |

### Resource management

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| CPU requests and memory limits | High | Yes | `unset-cpu-requirements`, `unset-memory-requirements` |
| HPA min/max replicas within cluster capacity | Medium | No | Requires live cluster context |

### Pod security context

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| Non-root users, read-only root FS, allowPrivilegeEscalation: false | High | Yes | `run-as-non-root`, `no-read-only-root-fs`, `privilege-escalation-container` |
| No privileged containers; no hostNetwork / hostPID / hostIPC | Critical | Yes | `privileged-container`, `host-network`, `host-pid`, `host-ipc` |
| Drop dangerous capabilities; avoid unsafe sysctls / proc mounts | High | Yes | `drop-net-raw-capability`, `unsafe-sysctls`, `unsafe-proc-mount` |
| Never mount Docker socket or sensitive host paths | Critical | Yes | `docker-sock`, `sensitive-host-mounts`, `writable-host-mount` |

### RBAC and service accounts

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| Least-privilege RBAC; no cluster-admin bindings | Critical | Yes | `cluster-admin-role-binding`, `wildcard-in-rules` |
| Dedicated ServiceAccounts per workload | Medium | Yes | `default-service-account`, `non-existent-service-account` |
| Scoped access; no wildcard verbs on sensitive resources | Critical | Yes | `wildcard-in-rules` |

### Network security

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| NetworkPolicies default-deny with explicit allows | High | Yes | `non-isolated-pod` |
| Minimize exposure; justify NodePort / LoadBalancer | High | Yes | `exposed-services`, `ssh-port` |

### Image hygiene

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| Immutable tags; not `latest` or untagged | High | Yes | `latest-tag` |
| Scan images in CI/registry; block critical CVEs | High | No | Requires a registry or runtime scanner |

### Secrets and credentials

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| No long-lived cloud IAM keys in Secrets | Critical | No | Secret values are opaque to static analysis |
| Mount secrets as files; avoid plaintext values in env vars | High | No | Requires semantic understanding of env var content |

### OpenShift-specific

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| SCCs aligned to workload needs | Critical | Yes | `scc-deny-privileged-container` |
| No user workloads on infra / control-plane nodes | High | No | Requires knowledge of cluster node taints at runtime |
| Enterprise identity (OAuth/OIDC); disable kubeadmin | Critical | No | Cluster-level configuration, not a manifest |

### Storage

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| Reclaim policies match intent; resolve Pending PVCs | Medium | No | PV/PVC lifecycle events occur at runtime |

### API hygiene

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| Use supported API versions; migrate off deprecated beta | High | Yes | `no-extensions-v1beta` |

### Cluster hygiene

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| Remove unused/orphaned resources | Low | No | Static analysis cannot determine runtime reference liveness |

### Manifest conventions (Style)

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| YAML keys in alphabetical order | Style | Yes | `sorted-keys` |
| No privileged ports (< 1024) in containers | Style | Yes | `privileged-ports` |

---

## What kube-linter cannot cover

| Gap | Reason |
|-----|--------|
{{GAP_ROWS}}

---

## Compared to Popeye

kube-linter runs **pre-deploy** against manifests — no cluster required. It has stronger security coverage (privileged containers, capabilities, RBAC, sensitive mounts) but cannot see runtime health, HPA capacity, or orphaned resources. Use both: kube-linter as a CI gate before deploy; Popeye as a post-deploy cluster audit.
````

---

## Notes

- Update the coverage counts in the summary whenever practices are added to `BEST_PRACTICES.md`.
- If a new kube-linter check exists that covers a practice currently marked `No`, update that row.
- The VERSION string is on line 1 of `reports/kube-linter.txt` (e.g. `KubeLinter 0.8.3`).
- Do not include per-object hit counts in the scorecard — those belong in a scan report, not a tool evaluation.
