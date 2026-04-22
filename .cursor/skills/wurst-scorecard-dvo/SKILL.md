---
name: wurst-scorecard-dvo
description: Evaluates DVO's (Deployment Validation Operator) coverage of BEST_PRACTICES.md — produces scorecards/dvo.md as a tool capability matrix (what % of best practices does DVO have a check for?), not a cluster report. Requires a live OpenShift cluster with DVO deployed. Use when asked to score DVO, assess tool coverage, or refresh scorecards/dvo.md.
---

# wurst-scorecard-dvo

The scorecard answers: **"For each best practice in `BEST_PRACTICES.md`, does DVO have a check that can detect violations?"**

It is a **tool capability matrix**, not a cluster health report. Live metric values are evidence that a check exists — they are not the primary metric.

> **Requires a live OpenShift cluster with DVO deployed.**
> Run `make dvo` first if DVO is not yet installed.

## Steps

**1. Confirm which checks DVO exposes**

```bash
bash .cursor/skills/wurst-scorecard-dvo/scripts/fetch-metrics.sh
```

The `=== CHECK DESCRIPTIONS ===` section lists every check DVO has registered, including those with zero current violations.

**2. Write scorecards/dvo.md**

Use the template below. For each practice, answer: **does DVO have a metric for this?**

- `Yes` — a metric exists; name it
- `Partial` — DVO covers some but not all aspects of the practice
- `No` — explain briefly why DVO cannot check this

Update coverage counts in the summary when practices are added to `BEST_PRACTICES.md`.

---

## Scorecard template

````markdown
# DVO — Best Practice Coverage Scorecard

> **Tool:** Deployment Validation Operator (DVO) v{{VERSION}} · namespace: `deployment-validation-operator`
> **Evaluated:** {{DATE}}
> **Test subjects:** Live OpenShift cluster (used to confirm checks fire)

## Coverage summary

| Metric | Value |
|--------|-------|
| Best practices in scope | {{TOTAL}} |
| Detectable by DVO | {{COVERED}} |
| Partially detectable | {{PARTIAL}} |
| Not detectable | {{NOT_COVERED}} |
| **Coverage score** | **{{PCT}}%** ({{PCT_NO_STYLE}}% excluding Style-level practices) |

> DVO is a **live cluster operator** — it watches Kubernetes events in real time and exposes findings as Prometheus metrics.
> Its scope is deliberately narrow: a small set of high-signal checks aimed at the most common production misconfigurations.
> It is not designed to be a comprehensive policy engine.

---

## Coverage matrix

`Yes` = DVO has a metric for this practice.
`Partial` = DVO covers part of the practice but not all aspects.
`No` = outside what DVO can verify.

### Namespaces

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| Dedicated namespaces; avoid `default` for workloads | Medium | No | No DVO check |
| ResourceQuota and LimitRange per namespace | High | No | No DVO check |

### Workload reliability

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| At least three replicas | High | No | No DVO check |
| PodDisruptionBudget for every multi-replica workload | High | No | No DVO check |
| Pod anti-affinity / topology spread | Medium | No | No DVO check |
| Node affinity rules | Medium | No | No DVO check |
| Liveness and readiness probes with correct ports | High | No | No DVO check |
| Rolling update strategy | Medium | No | No DVO check |
| Use controllers not bare pods | Medium | No | No DVO check |
| Named container ports | Low | No | No DVO check |

### Resource management

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| CPU requests and memory limits | High | Yes | `deployment_validation_operator_unset_cpu_requirements`, `deployment_validation_operator_unset_memory_requirements` |
| HPA min/max replicas within cluster capacity | Medium | No | No DVO check |

### Pod security context

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| Non-root users, read-only root FS, allowPrivilegeEscalation: false | High | Partial | `deployment_validation_operator_run_as_non_root` (runAsNonRoot only; read-only FS and allowPrivilegeEscalation not checked) |
| No privileged containers; no hostNetwork / hostPID / hostIPC | Critical | No | No DVO check |
| Drop dangerous capabilities; avoid unsafe sysctls / proc mounts | High | No | No DVO check |
| Never mount Docker socket or sensitive host paths | Critical | No | No DVO check |

### RBAC and service accounts

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| Least-privilege RBAC; no cluster-admin bindings | Critical | No | No DVO check |
| Dedicated ServiceAccounts per workload | Medium | No | No DVO check |
| Scoped access; no wildcard verbs on sensitive resources | Critical | No | No DVO check |

### Network security

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| NetworkPolicies default-deny with explicit allows | High | Yes | `deployment_validation_operator_non_isolated_pod` |
| Minimize exposure; justify NodePort / LoadBalancer | High | No | No DVO check |

### Image hygiene

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| Immutable tags; not `latest` or untagged | High | No | No DVO check |
| Scan images in CI/registry; block critical CVEs | High | No | No DVO check |

### Secrets and credentials

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| No long-lived cloud IAM keys in Secrets | Critical | No | Secret values not inspectable |
| Mount secrets as files; avoid plaintext values in env vars | High | No | Cannot distinguish credential-like env var values |

### OpenShift-specific

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| SCCs aligned to workload needs | Critical | No | No DVO check |
| No user workloads on infra / control-plane nodes | High | No | No DVO check |
| Enterprise identity (OAuth/OIDC); disable kubeadmin | Critical | No | Cluster-level configuration |

### Storage

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| Reclaim policies match intent; resolve Pending PVCs | Medium | No | No DVO check |

### API hygiene

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| Use supported API versions; migrate off deprecated beta | High | No | No DVO check |

### Cluster hygiene

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| Remove unused/orphaned resources | Low | No | No DVO check |

### Manifest conventions (Style)

| Best practice | Severity | Detectable? | DVO metric |
|---------------|----------|-------------|------------|
| YAML keys in alphabetical order | Style | No | No DVO check |
| No privileged ports (< 1024) in containers | Style | No | No DVO check |

---

## What DVO cannot cover

| Gap | Reason |
|-----|--------|
| Namespace isolation / quotas | No checks for namespace-level configuration |
| Replica count, PDBs, anti-affinity, scheduling | No workload topology or availability checks |
| Probes, update strategy, named ports | No lifecycle or wiring checks |
| HPA capacity planning | No cluster-capacity-aware checks |
| Read-only root FS / allowPrivilegeEscalation | Security context checks limited to runAsNonRoot |
| Privileged containers; host namespaces | No checks for hostNetwork, hostPID, hostIPC |
| Capabilities / sysctls / sensitive mounts | No kernel-surface or mount checks |
| RBAC scope and permissions | No RBAC analysis |
| NodePort / LoadBalancer exposure | No service exposure checks |
| Image tagging / CVE scanning | No image policy checks |
| Secret content inspection | Secret values not inspectable |
| SCCs | No OpenShift SCC checks |
| Infra node scheduling | No taint/toleration checks |
| Enterprise identity / kubeadmin | Cluster-level configuration |
| API version deprecation | No deprecated API checks |
| Orphaned resources | No reference-liveness checks |
| YAML conventions (Style) | Static manifest formatting |

---

## What DVO uniquely adds

DVO runs **inside the cluster as an operator** — it watches live events and exposes findings as Prometheus metrics that Alertmanager and the OpenShift Console can consume directly:

| DVO metric | Finding | Why other tools miss it |
|------------|---------|------------------------|
| `non_isolated_pod` | Deployment not selected by any NetworkPolicy | Detects isolation gaps at runtime even for pods created after linting |
| `unset_cpu_requirements` | Container missing CPU requests/limits | Runtime watch catches dynamically created workloads missed by CI |
| `unset_memory_requirements` | Container missing memory requests/limits | Same as above |
| `run_as_non_root` | Container not configured to run as non-root | Watches new deployments continuously; no re-scan needed |

Additionally, when the cluster is registered with Red Hat Hybrid Cloud Console, DVO findings surface automatically in the **Advisor** service without any extra configuration.

---

## Compared to kube-linter and Popeye

DVO covers {{PCT}}% of best practices — far less than kube-linter (64%) or Popeye (39%). Its value is **not breadth**: it is a **continuous runtime sentinel** that watches for a small set of high-priority misconfigurations as they happen, surfaces them as Prometheus metrics for alerting, and feeds the Red Hat Hybrid Cloud Console. Use DVO alongside static and batch tools, not instead of them.

| Tool | Coverage | Model | Best used for |
|------|----------|-------|---------------|
| kube-linter | 64% | Static (YAML) | Pre-deploy CI gate |
| Popeye | 39% | Batch (live cluster) | Post-deploy cluster audit |
| DVO | {{PCT}}% | Continuous (operator) | Always-on alerting + Red Hat Console |
````

---

## Notes

- Do not include per-resource violation counts or cluster health summaries — those belong in a scan report, not a tool evaluation.
- Update coverage counts whenever practices are added to `BEST_PRACTICES.md`.
- DVO v0.7.x exposes exactly 4 checks. If a future version adds checks that cover a practice currently marked `No` or `Partial`, update that row.
- The metrics endpoint is at `http://localhost:8383/metrics` inside the operator pod. Use the helper script to verify.
