# Popeye — Best Practice Coverage Scorecard

> **Tool:** Popeye (derailed/popeye) · exclusions: `spinach.yaml`
> **Evaluated:** 2026-04-22
> **Test subjects:** `ocp-wp-*` namespaces on a live OpenShift cluster (used to verify checks fire)

## Coverage summary

| Metric | Value |
|--------|-------|
| Best practices in scope | 43 |
| Detectable by Popeye | 21 |
| Partially detectable | 3 |
| Not detectable | 19 |
| **Coverage score** | **49%** (51% excluding Style-level practices) |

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
| At least three replicas | High | No | Popeye checks replica health, not minimum count |
| PodDisruptionBudget for every multi-replica workload | High | Yes | POP-206 |
| PDB `minAvailable` must be less than replica count | High | Yes | POP-901 |
| Each workload covered by at most one PodDisruptionBudget | Medium | Yes | POP-209 |
| No zero-scale deployments unless intentionally paused | Medium | Yes | POP-500 |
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
| Right-size requests and limits to match observed usage | Medium | Yes | POP-109, POP-110, POP-111, POP-112, POP-503, POP-504, POP-505, POP-506 |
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
| Disable SA token automounting on pods that don't call the API | High | Yes | POP-301, POP-303 |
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
| Restrict images to approved registries | High | Partial | POP-113 (requires allowlist configuration in `spinach.yaml`) |
| Scan images in CI/registry; block critical CVEs | High | No | Requires a registry or runtime scanner |

### Secrets and credentials

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| No long-lived cloud IAM keys in Secrets | Critical | No | Secret values are not inspectable |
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
| Use supported API versions; migrate off deprecated beta | High | Yes | POP-403 |

### Cluster hygiene

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| Remove unused/orphaned resources | Low | Yes | POP-400 |

### Ingress hygiene

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| Ingress backend services and ports must exist | Medium | Yes | POP-1401, POP-1402 |
| Use named ports in Ingress backends | Low | Yes (Style) | POP-1403 |

### Batch workloads

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| CronJobs must not be left accidentally suspended | Medium | Yes | POP-1500 |
| CronJobs must run successfully on schedule | Medium | Yes | POP-1502 |

### Manifest conventions (Style)

| Best practice | Severity | Detectable? | POP code(s) |
|---------------|----------|-------------|-------------|
| YAML keys in alphabetical order | Style | No | No Popeye check |
| No privileged ports (< 1024) in containers | Style | No | No Popeye check |

---

## What Popeye cannot cover

| Gap | Reason |
|-----|--------|
| Dedicated namespaces | No check for workloads in `default` namespace |
| ResourceQuota / LimitRange | No namespace quota checks |
| Replica count minimums | Checks availability, not whether count meets a floor |
| Pod anti-affinity / node affinity | No scheduling topology checks |
| Rolling update strategy | No update strategy checks |
| Read-only root FS / allowPrivilegeEscalation | Security context checks are limited to run-as-root |
| Privileged containers; host namespaces | No checks for hostNetwork, hostPID, hostIPC, privileged |
| Capabilities / sysctls / sensitive mounts | No checks for NET_RAW, proc mounts, docker socket |
| Least-privilege RBAC / wildcard verbs | No RBAC permission scope checks |
| Secret content inspection | Secret values not inspectable |
| SCCs | No OpenShift SCC checks |
| Infra node scheduling | No taint/toleration scope checks |
| Enterprise identity / kubeadmin | Cluster-level configuration |
| Image CVE scanning | Requires a registry or runtime scanner; POP-113 allowlist check needs explicit registry config |
| YAML conventions (Style) | Static manifest formatting |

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
| POP-403 | Deprecated API groups in live objects | Static manifests may pass; kube-linter checks API versions but Popeye sees what is actually running |
| POP-109–112, 503–506 | Resource thresholds and right-sizing vs. actual usage | No static analyzer has access to live metrics |
| POP-1500/1502 | CronJob suspended or failing on schedule | Requires scheduler state and job history |

---

## Compared to kube-linter

Popeye covers 49% of the 43 best practices vs kube-linter's 53% on the same list, but the two tools are **complementary, not competing**. kube-linter has deeper static security coverage (RBAC, capabilities, `dangling-ingress`, `pdb-min-available`); Popeye has runtime health visibility (right-sizing, deprecated APIs in live objects, CronJob state, HPA capacity) that static analysis cannot provide. Run kube-linter as a pre-deploy CI gate; run Popeye as a post-deploy cluster audit.
