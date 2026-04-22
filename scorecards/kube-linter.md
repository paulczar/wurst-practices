# kube-linter — Best Practice Coverage Scorecard

> **Tool:** KubeLinter 0.8.3 · config: `kube-linter.yaml` (all built-in checks enabled)
> **Evaluated:** 2026-04-22
> **Test subjects:** `manifests/` (deliberately bad examples — used to verify checks fire)

## Coverage summary

| Metric | Value |
|--------|-------|
| Best practices in scope | 43 |
| Detectable by kube-linter | 23 |
| Not statically detectable | 20 |
| **Coverage score** | **53%** (51% excluding Style-level practices) |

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
| PDB `minAvailable` must be less than replica count | High | Yes | `pdb-min-available` |
| Each workload covered by at most one PodDisruptionBudget | Medium | No | No overlapping-PDB check |
| No zero-scale deployments unless intentionally paused | Medium | No | `minimum-three-replicas` enforces 3+ replicas, not the zero-only case |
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
| Right-size requests and limits to match observed usage | Medium | No | Requires live resource metrics, not static YAML |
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
| Disable ServiceAccount token automounting on pods that do not call the API | High | No | No `automountServiceAccountToken` check in current version |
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
| Restrict images to approved registries | High | No | No image-registry allowlist check in current version |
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
| Remove unused/orphaned resources | Low | No | Static analysis cannot determine whether a resource is referenced at runtime |

### Ingress hygiene

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| Ingress backend services and ports must exist | Medium | Yes | `dangling-ingress` (service; validates backend references) |
| Use named ports in Ingress backends | Low | No | No Ingress-backend named-port check |

### Batch workloads

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| CronJobs must not be left accidentally suspended | Medium | No | No CronJob suspend check |
| CronJobs must run successfully on schedule | Medium | No | Runtime scheduler / job status not visible to static analysis |

### Manifest conventions (Style)

| Best practice | Severity | Detectable? | Check(s) |
|---------------|----------|-------------|----------|
| YAML keys in alphabetical order | Style | Yes | `sorted-keys` |
| No privileged ports (< 1024) in containers | Style | Yes | `privileged-ports` |

---

## What kube-linter cannot cover

| Gap | Reason |
|-----|--------|
| ResourceQuota / LimitRange per namespace | Checks pod specs, not namespace-level policy objects |
| PodDisruptionBudget presence | No built-in check exists in current version |
| Named container ports | No built-in check exists in current version |
| Use controllers not bare pods | No built-in check for unmanaged Pods |
| HPA capacity planning | Requires knowledge of total cluster resources |
| Image CVE scanning | Requires a registry or runtime scanner (Trivy, Grype, ACS) |
| Secret content inspection | Secret values are not readable from manifests |
| Plaintext secrets in env vars | Cannot distinguish credential-like values semantically |
| Infra / control-plane node scheduling | Requires cluster runtime taint information |
| Enterprise identity / kubeadmin | Cluster configuration, not manifests |
| Storage reclaim policies | Lifecycle events happen post-deploy |
| Unused/orphaned resources | Cannot determine liveness of references statically |
| Overlapping PodDisruptionBudgets | No selector-overlap check |
| Zero-scale vs low-replica | `minimum-three-replicas` is a 3+ floor, not a non-zero-only rule |
| Resource right-sizing | Requires live metrics |
| ServiceAccount token automounting | No `automountServiceAccountToken` check in 0.8.3 |
| Image registry allowlist | No allowlist check |
| Ingress backend named ports | No dedicated check |
| CronJob health / suspended schedules | No CronJob state checks |

---

## Compared to Popeye

kube-linter runs **pre-deploy** against manifests — no cluster required. It has stronger static security coverage (RBAC, capabilities, `dangling-ingress`, `pdb-min-available`) but cannot see runtime health, HPA capacity, or orphaned resources. On the current 43-practice list, kube-linter covers **53%** vs Popeye **49%**; the tools are **complementary, not competing**. Use kube-linter as a CI gate before deploy; Popeye as a post-deploy cluster audit.
