# Kubernetes and OpenShift best practices

This document is the **recommended** counterpart to the deliberately bad manifests under [`manifests/`](manifests/).
It states what good looks like and **how severe** it is when teams skip those controls.

For the mapping from bad examples to tools and files, see the table in [README.md](README.md).

## Severity levels

Use these levels to prioritize remediation and policy gates.
They describe **typical** impact; your environment (multi-tenant production, regulated data, SLOs) may raise or lower urgency.

| Level | Meaning |
|-------|---------|
| **Critical** | Likely **cluster or tenant compromise**, major data exposure, or loss of **strong isolation** between workloads or namespaces. Often exploitable without unusual conditions. |
| **High** | **Serious security** weakness, **frequent or prolonged outages** under realistic failures, or **clear compliance** failure. Strong candidate for blocking deploys. |
| **Medium** | **Reduced resilience**, harder operations, **noisy neighbor** or capacity risk, or **slower incident detection**. Fix in planned work; may be policy warnings. |
| **Low** | **Hygiene with real future consequence** — upgrade risk, operational friction, drift, or audit findings. Worth fixing in planned work; should not block deploys. |
| **Style** | **Consistency and readability conventions only.** No operational, security, or compliance impact. Linter findings at this level are informational; they must never block deploys or CI gates. |

**Impact types** called out below: **Security**, **Availability**, **Operations**, **Compliance**, **Upgrade** (API/deprecation risk).

## Namespaces, quotas, and limits

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **Dedicated namespaces** per app/team/environment; avoid running user workloads in `default`. | Medium | **Operations:** naming collisions and RBAC mistakes; harder blast-radius control. **Compliance:** weak ownership boundaries. Contrast: [`10-api-hygiene/default-namespace-deploy.yaml`](manifests/10-api-hygiene/default-namespace-deploy.yaml). |
| **ResourceQuota** and **LimitRange** per namespace (or higher-level policy) so aggregate usage and per-pod defaults are bounded. | High | **Availability / Operations:** noisy neighbor, unbounded scheduling, surprise eviction. **Compliance:** common control expectation in regulated environments. Contrast: [`00-namespaces/`](manifests/00-namespaces/). |

## Workload reliability

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **At least three replicas** for stateless services where HA is required. Three is the minimum to tolerate one replica loss while still having a spread across failure domains. | High | **Availability:** single point of failure; upgrades and node drains break service. Contrast: [`01-workload-reliability/single-replica-deploy.yaml`](manifests/01-workload-reliability/single-replica-deploy.yaml). |
| **PodDisruptionBudget** for every multi-replica workload to prevent simultaneous eviction of all replicas during node drains and cluster upgrades. | High | **Availability:** without a PDB, all replicas can be evicted at once during voluntary disruptions even if replica count is healthy. Contrast: [`01-workload-reliability/no-pdb-deploy.yaml`](manifests/01-workload-reliability/no-pdb-deploy.yaml). |
| **PodDisruptionBudget `minAvailable` must be less than the replica count**; setting `minAvailable` equal to or greater than replicas makes all voluntary disruptions impossible. | High | **Availability:** node drains and cluster upgrades stall indefinitely; operators cannot safely cordon nodes without force-deleting pods. |
| **Each workload covered by at most one PodDisruptionBudget**; overlapping PDB selectors cause the most restrictive one to silently win. | Medium | **Operations:** unpredictable disruption behaviour during node drains; may block upgrades without surfacing a clear error. |
| **No zero-scale deployments** unless intentionally paused; a Deployment scaled to 0 stops serving traffic entirely with no pod probe failures to trigger alerts. | Medium | **Availability / Operations:** silent outage; monitoring focused on pod health misses a workload that has vanished from the scheduler. |
| **Pod anti-affinity** (or topology spread) so replicas do not land on one node when failure domains matter. | Medium | **Availability:** correlated failure during node/network incidents. Contrast: [`01-workload-reliability/no-antiaffinity-deploy.yaml`](manifests/01-workload-reliability/no-antiaffinity-deploy.yaml). |
| **Node affinity** rules to control which node pools or zones workloads are eligible to run on. | Medium | **Availability / Operations:** workloads may land on inappropriate nodes (wrong instance type, zone, or taint profile), causing performance issues or unexpected evictions. |
| **Liveness and readiness** probes (and startup where needed) with correct ports and thresholds. | High | **Availability:** traffic to not-ready pods; slow or missing restart on deadlock. **Operations:** harder diagnosis. Contrast: [`01-workload-reliability/no-probes-deploy.yaml`](manifests/01-workload-reliability/no-probes-deploy.yaml). |
| **Rolling update strategy** with sensible `maxUnavailable` / `maxSurge` for your risk tolerance. | Medium | **Availability:** larger blast radius during rollouts. Contrast: [`01-workload-reliability/recreate-strategy-deploy.yaml`](manifests/01-workload-reliability/recreate-strategy-deploy.yaml). |
| **Use controllers** (Deployment, StatefulSet, DaemonSet, Job) rather than bare Pods. | Medium | **Availability:** bare pods are not rescheduled after node failure; only controller-managed pods are. |
| **Named container ports** and consistent Service selectors. | Low | **Operations:** ambiguous wiring and brittle network policy or monitoring. Contrast: [`01-workload-reliability/unnamed-ports-deploy.yaml`](manifests/01-workload-reliability/unnamed-ports-deploy.yaml). |

## Resource management

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **CPU requests** and **memory limits** (and usually memory requests) set from observed usage. | High | **Availability:** CPU starvation, OOM kills, unpredictable scheduling. **Operations:** cluster autoscaling and capacity planning are unreliable. Contrast: [`02-resource-management/`](manifests/02-resource-management/). |
| **Right-size requests and limits** to match observed usage; values far below actual consumption starve the scheduler, values far above mask leaks and waste node capacity. | Medium | **Availability / Operations:** CPU starvation or OOM kills when limits are too tight; inaccurate cluster autoscaling and wasted capacity when they are too loose. |
| **HPA min/max replicas sized within cluster capacity**: the sum of all HPAs at max scale must not exceed available cluster CPU and memory. | Medium | **Availability:** if all HPAs fire simultaneously the cluster cannot satisfy requests, causing widespread scheduling failures and potential cascading outages. |

## Pod security context

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **Non-root** users, **read-only root filesystem** where possible, and **allowPrivilegeEscalation: false** unless required. | High | **Security:** container breakout and persistence are easier. **Compliance:** fails common baselines. Contrast: [`03-security-context/`](manifests/03-security-context/). |
| **No privileged** containers; avoid **hostNetwork**, **hostPID**, **hostIPC** unless strictly necessary. | Critical | **Security:** host-level access and lateral movement; breaks namespace isolation assumptions. Contrast: [`03-security-context/privileged-pod.yaml`](manifests/03-security-context/privileged-pod.yaml), [`03-security-context/host-networking.yaml`](manifests/03-security-context/host-networking.yaml). |
| **Drop dangerous capabilities** (e.g. **NET_RAW**) and avoid unsafe **sysctls** / **proc** mounts. | High | **Security:** network abuse, kernel surface, and bypass of network policy assumptions. Contrast: [`03-security-context/net-raw-capability.yaml`](manifests/03-security-context/net-raw-capability.yaml). |
| **Never mount** Docker socket or other **sensitive host paths** into application pods. | Critical | **Security:** full node compromise from within the container. Contrast: [`03-security-context/docker-sock-mount.yaml`](manifests/03-security-context/docker-sock-mount.yaml). |

## RBAC and service accounts

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **Least-privilege RBAC**: avoid `cluster-admin` bindings to users or broad wildcard rules. | Critical | **Security:** full cluster takeover; persistence via controllers or secrets. Contrast: [`04-rbac-and-identity/cluster-admin-binding.yaml`](manifests/04-rbac-and-identity/cluster-admin-binding.yaml). |
| **Dedicated ServiceAccounts** per workload; do not rely on the **default** SA for apps. | Medium | **Security / Operations:** unclear identity for audit; accidental default permissions. Contrast: [`04-rbac-and-identity/default-sa-deploy.yaml`](manifests/04-rbac-and-identity/default-sa-deploy.yaml). |
| **Disable ServiceAccount token automounting** (`automountServiceAccountToken: false`) on pods that do not call the Kubernetes API. | High | **Security:** a mounted token is a valid API credential; any container compromise in the pod can be used to query or mutate cluster state, even when the app has no legitimate need for API access. |
| **Scoped access** to Secrets and pod creation; no blanket `*` verbs on sensitive resources. | Critical | **Security:** credential theft and workload injection. Contrast: [`04-rbac-and-identity/`](manifests/04-rbac-and-identity/). |

## Network security

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **NetworkPolicies** default-deny with explicit allows for required traffic. | High | **Security:** lateral movement inside the cluster; overly broad east-west traffic. Contrast: workload namespaces under [`05-network-security/`](manifests/05-network-security/). |
| **Minimize exposure**: prefer ClusterIP/internal paths; justify **NodePort** and **LoadBalancer**; avoid SSH-like ports on workloads. | High | **Security:** larger attack surface and accidental internet exposure. **Compliance:** often flagged in assessments. Contrast: [`05-network-security/nodeport-service.yaml`](manifests/05-network-security/nodeport-service.yaml). |

## Image hygiene

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **Immutable tags** (digest or version pin), not `latest` or floating tags in production. | High | **Security / Operations:** surprise upgrades, unrepeatable deploys, harder incident response. Contrast: [`06-image-hygiene/`](manifests/06-image-hygiene/). |
| **Restrict images to approved registries**; images from arbitrary public registries introduce supply-chain risk and compliance violations. | High | **Security / Compliance:** malicious or compromised images from untrusted sources; audit failures for regulated workloads. |
| **Scan images** in CI/registry and block critical CVEs per policy. | High | **Security / Compliance:** known-vulnerable dependencies ship to prod. |

## Secrets and credentials

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **No long-lived cloud IAM keys** in Secrets; prefer OIDC/workload identity or short-lived tokens. | Critical | **Security:** key leakage equals durable cloud takeover. Contrast: [`07-secrets-and-credentials/iam-secret.yaml`](manifests/07-secrets-and-credentials/iam-secret.yaml). |
| **Mount secrets** as files or use secret stores; avoid **plaintext secret-like values** in env vars where logs and dumps expose them. | High | **Security / Compliance:** secrets in logs, crash dumps, and support bundles. Contrast: [`07-secrets-and-credentials/env-var-secret-deploy.yaml`](manifests/07-secrets-and-credentials/env-var-secret-deploy.yaml). |

## OpenShift-specific

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **SCCs / security constraints** aligned to workload needs; avoid permissive custom SCCs for normal apps. | Critical | **Security:** broad pod capabilities and weaker isolation. Contrast: [`08-openshift-specific/permissive-scc.yaml`](manifests/08-openshift-specific/permissive-scc.yaml). |
| **Do not schedule** user workloads onto **infra** or **control-plane** nodes without strong justification. | High | **Availability / Security:** starves platform components or widens blast radius. Contrast: [`08-openshift-specific/infra-node-pod.yaml`](manifests/08-openshift-specific/infra-node-pod.yaml). |
| **Enterprise identity** (OAuth/OIDC) and **disable default kubeadmin** after bootstrap in real environments. | Critical | **Security / Compliance:** shared break-glass credentials and weak accountability. See notes in [`08-openshift-specific/`](manifests/08-openshift-specific/). |

## Storage

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **Reclaim policies and binding** match intent; clean up **Released** PVs and fix **Pending** PVCs promptly. | Medium | **Availability / Operations:** apps cannot start or storage leaks cost. Contrast: [`09-storage/`](manifests/09-storage/). |

## API hygiene and upgrades

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **Use supported API versions**; migrate off deprecated beta APIs before upgrades. | High | **Upgrade:** broken applies, removed APIs, failed controllers after cluster upgrades. Contrast: [`10-api-hygiene/extensions-v1beta1-ingress.yaml`](manifests/10-api-hygiene/extensions-v1beta1-ingress.yaml). |

## Cluster hygiene

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **Remove unused resources** (orphaned ConfigMaps, Secrets, Services, RBAC objects, PVCs) that nothing references. | Low | **Operations:** audit noise and harder incident response. **Security:** unused Secrets persist without rotation and may contain valid credentials. |

## Ingress hygiene

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **Ingress backend services and ports must exist**; dangling Ingress rules (service or port no longer present) produce silent 502/503 errors for users. | Medium | **Operations / Availability:** requests routed to the Ingress class fail; the Ingress object itself appears healthy, making the root cause hard to diagnose. |
| **Use named ports in Ingress backends** rather than port numbers. | Low | **Operations:** same brittle-wiring risk as unnamed container ports — a port renumber breaks routing without a schema error. |

## Batch workloads

| Best practice | Severity if ignored | Impact if you do not follow it |
|---------------|---------------------|--------------------------------|
| **CronJobs must not be left accidentally suspended**; a suspended CronJob runs no scheduled jobs and produces no pod events or probe failures to trigger alerts. | Medium | **Availability / Operations:** silent data pipeline, backup, or maintenance task failure; pod-focused monitoring does not detect a missing schedule. |
| **CronJobs must run successfully on schedule**; a CronJob that has never run or that consistently fails requires active alerting beyond pod-level health checks. | Medium | **Availability:** data loss, missed SLA-bound tasks, or expired credentials accumulate silently over time. |

## Manifest conventions

Style-level items. Linters may report these; they must never block deploys.

| Convention | Severity | Notes |
|------------|----------|-------|
| **YAML keys in alphabetical order** within each mapping object. | Style | Enforced by the `sorted-keys` kube-linter check. Aids diff readability and tooling consistency; no operational impact if skipped. |
| **No privileged ports** (`< 1024`) in containers. | Style | Enforced by the `privileged-ports` kube-linter check. Containers should bind to unprivileged ports; the Service layer handles external exposure. |

## Using this with policy tools

- **kube-linter**, **Popeye**, **Insights / DVO**, and admission policies encode many of these practices as **automated checks**.
- Severity here is **outcome-oriented**; a linter may still report an issue as *Error* or *Warning* based on its own defaults.
- Suggested CI gate policy by severity:

| Severity | Gate behaviour |
|----------|----------------|
| **Critical / High** | Block the deploy; require an explicit exception to proceed. |
| **Medium** | Warn and file a tracking issue; do not block. |
| **Low** | Warn; fix in planned work. |
| **Style** | Report only — never block. Consider excluding from gates entirely. |
