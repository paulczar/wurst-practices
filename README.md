<p align="center">
  <img src="logos/logo-readme.png" width="640" height="349" alt="Wurst Practices — hope for the best, test for the wurst" />
</p>

# Wurst Practices

*Hope for the best, test for the wurst.*

This repo has two related purposes:

**1. Test subjects** — Deliberately misconfigured Kubernetes/OpenShift manifests that exercise cluster sanitizers and policy tools (**Popeye**, **kube-linter**, **Red Hat Insights / DVO**). Each manifest is a named bad practice, intended to trigger specific tool findings.

**2. Tool evaluation** — Scorecards that measure what percentage of our [best practices](BEST_PRACTICES.md) each tool can actually detect, and what it fundamentally cannot cover. The scorecards evaluate the *tools*, not the manifests.

**Do not deploy to production.** Use a disposable lab cluster or namespace-scoped testing only.

## Tool coverage leaderboard

> Evaluated: 2026-04-22 · denominator: 43 practices in `BEST_PRACTICES.md`

| Tool | Practices covered | Score | Model | Best used for |
|------|------------------|-------|-------|---------------|
| [kube-linter](scorecards/kube-linter.md) | 23 / 43 | **53%** (51% excl. Style) | Static (YAML) | Pre-deploy CI gate |
| [Popeye](scorecards/popeye.md) | 21 (+ 3 partial) / 43 | **49%** (51% excl. Style) | Batch (live cluster) | Post-deploy cluster audit |
| [DVO](scorecards/dvo.md) | 2 (+ 1 partial) / 43 | **5%** (5% excl. Style) | Continuous (operator) | Always-on Prometheus alerting |

> `Yes` only — partial checks are noted but not counted in the score.
> Tools are complementary: run kube-linter pre-deploy, Popeye post-deploy, DVO continuously.

## Recommended for GitOps and live clusters

For teams maintaining infrastructure as code, a practical split is:

- **kube-linter in CI** (for example **GitHub Actions** on each pull request to a GitOps repo) against the rendered or committed manifests. That catches many policy and hygiene issues *before* they merge, while feedback is still cheap.

- **Popeye in the cluster** on a **schedule** (a **CronJob** or one-shot **Job** with a `ServiceAccount` that can list what you need to audit). That reflects **what the API server is actually running**: drift, hand-applied changes, and runtime-only problems that never appeared in the branch you just linted.

Together, the two cover **intended** state in git and **observed** state in the cluster. They are complementary, not redundant.

A **worked example** of that pattern lives under [examples/popeye-prometheus-grafana/](examples/popeye-prometheus-grafana/): Popeye CronJob → Pushgateway → Prometheus → Grafana (`make apply-popeye-obs`). Example Grafana captures **before** and **after** applying this repo’s manifests are in [assets/](assets/) (`grafana-before.png`, `grafana-after.png`).

Popeye can also emit **Prometheus-format** output and, in many setups, **push** metrics to a **Prometheus Pushgateway** so **Grafana** can chart scores or findings over time. That pattern is a batch scan bridged into metrics, not a long-running exporter. Validate the exact `popeye` flags, Pushgateway, and scrape config in *your* environment; behavior can vary by version and gateway implementation.

On **OpenShift**, **DVO** (and Insights where enabled) still fills the **continuous operator** role for a small, high-signal set of rules as Prometheus metrics. Use it alongside the above, not as a full substitute for periodic Popeye or CI kube-linter.

## References

| Document | Purpose |
|----------|---------|
| [BEST_PRACTICES.md](BEST_PRACTICES.md) | Recommended controls with severity levels and CI gate guidance |
| [scorecards/kube-linter.md](scorecards/kube-linter.md) | kube-linter tool coverage scorecard (53% of best practices detectable) |
| [scorecards/popeye.md](scorecards/popeye.md) | Popeye tool coverage scorecard (49% of best practices detectable) |
| [scorecards/dvo.md](scorecards/dvo.md) | DVO tool coverage scorecard (5% of best practices detectable; continuous alerting model) |

## Layout

| Directory | Purpose |
|-----------|---------|
| [logos/](logos/) | Project logo: [logo-readme.png](logos/logo-readme.png) (README), [logo-original.png](logos/logo-original.png) (full size, ~2.8k px) |
| [assets/](assets/) | Grafana **Popeye (lab)** screenshots: before / after applying bad-practice manifests |
| [examples/popeye-prometheus-grafana/](examples/popeye-prometheus-grafana/) | Lab example: in-cluster Popeye, Pushgateway, Prometheus, Grafana |
| [manifests/00-namespaces/](manifests/00-namespaces/) | Project namespaces (no quotas, limit ranges, or network policies) |
| [manifests/01-workload-reliability/](manifests/01-workload-reliability/) | Replicas, probes, anti-affinity, PDBs, update strategy |
| [manifests/02-resource-management/](manifests/02-resource-management/) | Missing requests/limits |
| [manifests/03-security-context/](manifests/03-security-context/) | Privileged pods, host namespaces, capabilities, mounts |
| [manifests/04-rbac-and-identity/](manifests/04-rbac-and-identity/) | Over-privileged RBAC, default SA |
| [manifests/05-network-security/](manifests/05-network-security/) | Exposed services, SSH port, no network policy |
| [manifests/06-image-hygiene/](manifests/06-image-hygiene/) | `latest` / untagged images |
| [manifests/07-secrets-and-credentials/](manifests/07-secrets-and-credentials/) | Static credentials, secrets in env |
| [manifests/08-openshift-specific/](manifests/08-openshift-specific/) | SCCs, infra/control-plane scheduling, OAuth/kubeadmin notes |
| [manifests/09-storage/](manifests/09-storage/) | Pending PVCs, stray PVs |
| [manifests/10-api-hygiene/](manifests/10-api-hygiene/) | Deprecated APIs, `default` namespace workload |

## Quick start

Run these from the repository root (`make help` lists all targets):

```bash
# Static analysis (no cluster required; output → reports/kube-linter.txt)
make lint

# Apply to a lab cluster (requires oc/kubectl and appropriate permissions)
make apply

# Popeye CronJob + Pushgateway + Prometheus + Grafana (see examples/popeye-prometheus-grafana/)
make apply-popeye-obs

# Live cluster scan (requires popeye and cluster credentials; output under reports/)
make popeye

# Deploy Deployment Validation Operator for Red Hat Insights (OpenShift only; no-op on vanilla k8s)
make dvo

# Run all three tools in sequence (use make -k scan to continue past non-zero exits)
make scan
```

### Red Hat Insights / DVO

- Install **Deployment Validation Operator** on OpenShift and connect the cluster to Hybrid Cloud Console; workload rules overlap with [kube-linter](https://github.com/stackrox/kube-linter) (see Red Hat article 6991377).
- **Insights Advisor** evaluates gathered cluster configuration; not every finding maps 1:1 to a manifest in this repo.

### kube-linter

Uses [kube-linter.yaml](kube-linter.yaml) with `addAllBuiltIn: true` to enable optional checks. A few **governance / style** checks (`required-annotation-email`, `required-label-owner`, `dnsconfig-options`) are excluded so output highlights deliberate misconfigurations rather than every object missing owner metadata. Run:

```bash
make lint
```

Non-zero exit code is expected when findings are present. Override the binary with `make lint KUBE_LINTER=/path/to/kube-linter` if it is not on `PATH`.

If **kube-linter** is not installed, use Homebrew or Linuxbrew: `brew install kube-linter`. For other install methods, see the [stackrox/kube-linter](https://github.com/stackrox/kube-linter) repository (README and linked documentation).

To invoke kube-linter directly (same flags as the Makefile target):

```bash
kube-linter lint manifests/ --config kube-linter.yaml
```

### Popeye

Popeye scans the **live** API server. Apply manifests first (`make apply`), then run `make popeye` (cluster-wide scan with exclusions in [`spinach.yaml`](spinach.yaml); one JSON and one HTML under `reports/` per run). Use the `popeye` binary directly if you need different flags.

If **popeye** is not installed, use Homebrew or Linuxbrew: `brew install derailed/popeye/popeye`. For other install methods, see the [derailed/popeye](https://github.com/derailed/popeye) repository.

## Bad practices → tools → manifests

Abbreviations: **P** = Popeye (representative codes from [popeye codes](https://github.com/derailed/popeye/blob/master/docs/codes.md)), **K** = kube-linter check name, **I** = Insights/DVO (thematic; exact rules vary by version).

| Bad practice | P | K | I | Manifest(s) |
|--------------|---|---|---|----------------|
| Namespace without quota / limit range | indirect | unset-* | DVO resources | `00-namespaces/namespaces.yaml` + workloads |
| No network policies | 1204, 1205 | `non-isolated-pod` | — | All workload namespaces |
| Single replica | 206 (PDB) | `minimum-three-replicas`* | fault tolerance | `01-workload-reliability/single-replica-deploy.yaml` |
| No anti-affinity (multi-replica) | — | `no-anti-affinity` | — | `01-workload-reliability/no-antiaffinity-deploy.yaml`, `statefulset-no-antiaffinity.yaml` |
| No liveness / readiness / any probes | 102–104 | `no-liveness-probe`, `no-readiness-probe` | — | `01-workload-reliability/no-probes-deploy.yaml`, `bad-probe-ports-deploy.yaml` |
| Non-rolling update | — | `no-rolling-update-strategy` | — | `01-workload-reliability/recreate-strategy-deploy.yaml` |
| Unnamed container ports | 108 | — | — | `01-workload-reliability/unnamed-ports-deploy.yaml` |
| No CPU requests / no memory limits | 106, 107 | `unset-cpu-requirements`, `unset-memory-requirements` | — | `02-resource-management/*.yaml` |
| Privileged / hostNetwork / hostPID / hostIPC | 302 | `privileged-container`, `host-network`, `host-pid`, `host-ipc` | security | `03-security-context/*.yaml` |
| Root, no read-only root FS, priv esc | 302 | `run-as-non-root`, `no-read-only-root-fs`, `privilege-escalation-container` | — | `03-security-context/*.yaml` |
| docker.sock / sensitive host mounts | — | `docker-sock`, `sensitive-host-mounts` | — | `03-security-context/docker-sock-mount.yaml`, `sensitive-host-mount.yaml` |
| NET_RAW not dropped | — | `drop-net-raw-capability` | — | `03-security-context/net-raw-capability.yaml` |
| Unsafe sysctls / Unmasked proc | — | `unsafe-sysctls`, `unsafe-proc-mount` | — | `03-security-context/unsafe-sysctls.yaml`, `unsafe-proc-mount.yaml` |
| cluster-admin binding | — | `cluster-admin-role-binding` | security | `04-rbac-and-identity/cluster-admin-binding.yaml` |
| Wildcard rules / secrets access / create pods | — | `wildcard-in-rules`, `access-to-secrets`, `access-to-create-pods`* | — | `04-rbac-and-identity/*.yaml` |
| default ServiceAccount / missing SA | 300, 307 | `default-service-account`, `non-existent-service-account` | — | `04-rbac-and-identity/default-sa-deploy.yaml`, `missing-sa-deploy.yaml` |
| NodePort / LoadBalancer | 1103 | `exposed-services`* | — | `05-network-security/nodeport-service.yaml`, `loadbalancer-service.yaml` |
| Container port 22 | — | `ssh-port` | — | `05-network-security/ssh-port.yaml` |
| latest / untagged image | 100, 101 | `latest-tag` | — | `06-image-hygiene/*.yaml` |
| IAM-like static keys in Secret | — | — | security hygiene | `07-secrets-and-credentials/iam-secret.yaml` |
| Secret-like env literals | — | `env-var-secret`, `read-secret-from-env-var`* | — | `07-secrets-and-credentials/env-var-secret-deploy.yaml` |
| Permissive custom SCC | — | `scc-deny-privileged-container` | — | `08-openshift-specific/permissive-scc.yaml` |
| Schedule onto infra / control-plane | — | — | best practice | `08-openshift-specific/infra-node-pod.yaml`, `master-node-pod.yaml` |
| No identity providers / kubeadmin | — | — | security | `08-openshift-specific/no-idp-oauth.md`, `kubeadmin-note.md` |
| PVC pending / PV available | 1003, 1000 | — | — | `09-storage/*.yaml` |
| Deprecated Ingress API | — | `no-extensions-v1beta` | upgrade risk | `10-api-hygiene/extensions-v1beta1-ingress.yaml` |
| Workload in `default` namespace | — | `use-namespace`* | — | `10-api-hygiene/default-namespace-deploy.yaml` |

\*Checks marked with an asterisk are optional in upstream kube-linter; this repo’s [kube-linter.yaml](kube-linter.yaml) uses `addAllBuiltIn: true` to include them where applicable.

## Cursor: scorecard skills

This repository includes [Agent skills](https://cursor.com/docs/context/rules#agent-skills) under [`.cursor/skills/`](.cursor/skills/). In **Cursor Chat**, type **`/`** and choose a skill (or type **`wurst-`** to narrow the list) so the agent follows the full procedure in that skill’s `SKILL.md`—mapping [BEST_PRACTICES.md](BEST_PRACTICES.md) to tool checks, updating the markdown scorecards, and (for the umbrella skill) syncing the leaderboard in this README.

| Skill | Slash command | Output | When you need it |
|-------|---------------|--------|------------------|
| kube-linter scorecard | `/wurst-scorecard-kube-linter` | [scorecards/kube-linter.md](scorecards/kube-linter.md) | Static only; no cluster |
| Popeye scorecard | `/wurst-scorecard-popeye` | [scorecards/popeye.md](scorecards/popeye.md) | Live cluster; apply manifests first if you want verification scans |
| DVO scorecard | `/wurst-scorecard-dvo` | [scorecards/dvo.md](scorecards/dvo.md) | OpenShift with DVO deployed |
| All scorecards + README leaderboard | `/wurst-scorecard` | All three scorecards + [README.md](README.md) leaderboard | After `BEST_PRACTICES.md` changes, or to refresh everything and reconcile percentages |

The scorecards describe **what each tool can detect** relative to our best-practice list, not whether your cluster is healthy. Run **`/wurst-scorecard`** last if you refreshed individual scorecards so the leaderboard and stale checks stay aligned (that skill uses [`.cursor/skills/wurst-scorecard/scripts/extract-scores.py`](.cursor/skills/wurst-scorecard/scripts/extract-scores.py) to compare denominators).

## Contributing a new bad practice

1. Pick or add a namespace in [manifests/00-namespaces/namespaces.yaml](manifests/00-namespaces/namespaces.yaml).
2. Add a small, **labeled** workload or policy manifest under the right `manifests/*` folder.
3. Annotate with `wurst-practices/triggers` (intended tool findings) and extend the table in this README.

For process, conventions, and code of conduct, see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Licensed under the [Apache License 2.0](LICENSE).

**Use at your own risk** for testing and education only. Manifests are deliberately
misconfigured and must not be deployed to production.
