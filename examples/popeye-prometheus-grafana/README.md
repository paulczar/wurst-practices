# Popeye + Pushgateway + Prometheus + Grafana

Example stack for a **lab cluster**: a **CronJob** runs [Popeye](https://github.com/derailed/popeye) cluster-wide, **pushes** Prometheus metrics to an in-cluster **Pushgateway**, **Prometheus** scrapes that gateway, and **Grafana** charts scores and findings.

This matches the pattern described in the [Popeye README](https://github.com/derailed/popeye/blob/master/README.md) (“Prom Queen”: `--push-gtwy-url`). It is **not** production-hardening: default Grafana credentials, emptyDir storage, and no TLS between components.

## Prerequisites

- `kubectl` with permission to create namespaces, Deployments, ClusterRoles, CronJobs, and (on OpenShift) **Routes**.
- Cluster DNS so pods can resolve `pushgateway`, `prometheus`, and `grafana` services in `ocp-wp-popeye-obs`.

## Deploy

From the repository root:

```bash
make apply-popeye-obs
# or
kubectl apply -k examples/popeye-prometheus-grafana
```

`make apply-popeye-obs` prints the Grafana password after apply (user is always **`admin`**; password is Secret `grafana-admin`, key **`admin-password`**). If you applied with plain `kubectl`:

```bash
kubectl -n ocp-wp-popeye-obs get secret grafana-admin -o jsonpath='{.data.admin-password}' | base64 -d; echo
```

**Login still fails after an upgrade?** Grafana only applies the bootstrap password when the data directory is empty. Restart the Deployment so a new pod picks up the Secret file mount and a fresh SQLite DB on the emptyDir:

```bash
kubectl apply -k examples/popeye-prometheus-grafana
kubectl -n ocp-wp-popeye-obs rollout restart deployment/grafana
```

**OpenShift / PSA `restricted`:** Manifests set `seccompProfile`, `capabilities.drop: ["ALL"]`, and `allowPrivilegeEscalation: false`, and avoid hard-coded `runAsUser` so the project UID range can apply. If you already applied an older revision, roll the workloads after pulling updates:

```bash
oc -n ocp-wp-popeye-obs rollout restart deployment/grafana deployment/prometheus deployment/pushgateway
```

## Trigger a scan sooner

The CronJob runs every **15 minutes**. To run once immediately:

```bash
kubectl -n ocp-wp-popeye-obs create job --from=cronjob/popeye popeye-manual-$(date +%s)
```

### Popeye Job failed?

`--force-exit-zero` only applies after the scan finishes successfully. **A failed Pushgateway push still fails the Job** (Popeye returns an error before that flag runs). Common causes: Pushgateway not ready yet, DNS, or network policy.

1. **Logs and pod status** (set `JOB` to your Job name):

   ```bash
   JOB=popeye-manual-1776837896   # example
   oc -n ocp-wp-popeye-obs logs "job/${JOB}" --all-containers=true
   oc -n ocp-wp-popeye-obs get pods -l "job-name=${JOB}" -o wide
   oc -n ocp-wp-popeye-obs describe pod -l "job-name=${JOB}"
   ```

2. **Confirm Pushgateway** is running: `oc -n ocp-wp-popeye-obs get pods -l app.kubernetes.io/name=pushgateway`

3. **`OOMKilled`** — cluster-wide scans need more RAM; re-apply after increasing `resources.limits.memory` for the `popeye` container in `cronjob-popeye.yaml` (default **4Gi**).

The CronJob includes an **init container** that waits for `http://pushgateway:9091/-/ready` (up to ~3 minutes). Re-apply the example if you deployed before that existed. On clusters that cannot pull `curlimages/curl`, change the init image in `cronjob-popeye.yaml` to one allowed by your platform.

## Access Grafana (Route, recommended on OpenShift)

The stack includes **Route `grafana`** with **edge TLS** (HTTPS at the cluster ingress; plain HTTP to the pod).

```bash
oc -n ocp-wp-popeye-obs get route grafana -o jsonpath='https://{.spec.host}{"\n"}'
```

Open that URL in a browser — user **`admin`**; password in Secret `grafana-admin` (key **`admin-password`**).

If **redirects or “invalid redirect URL”** appear after login, set Grafana’s public URL and roll the Deployment (hostname is from the command above):

```bash
HOST=$(oc -n ocp-wp-popeye-obs get route grafana -o jsonpath='{.spec.host}')
oc -n ocp-wp-popeye-obs set env deployment/grafana "GF_SERVER_ROOT_URL=https://${HOST}/"
oc -n ocp-wp-popeye-obs rollout status deployment/grafana
```

`route-grafana.yaml` is OpenShift-specific; applying this kustomization on a cluster **without** `route.openshift.io` will fail on that resource — use OpenShift or remove `route-grafana.yaml` from `kustomization.yaml`.

## Access UIs (port-forward)

```bash
kubectl -n ocp-wp-popeye-obs port-forward svc/grafana 3000:3000
kubectl -n ocp-wp-popeye-obs port-forward svc/prometheus 9090:9090
```

- **Grafana:** http://localhost:3000 — same credentials as the Route; port-forward skips TLS.
- **Prometheus:** http://localhost:9090 — try `popeye_cluster_score` in Graph.

After the first successful Popeye run, open Grafana → **Dashboards** → **Popeye (lab)**.

On a lab cluster, scores and findings move when you apply this repo’s bad-practice manifests (`make apply` from the repository root). The repository’s [assets/](../../assets/) folder includes two full-size captures of **Popeye (lab)** on the same stack—only cluster state changed between runs.

**Before** applying the wurst-practices manifests:

![Grafana Popeye dashboard before applying wurst-practices manifests](../../assets/grafana-before.png)

**After** applying them:

![Grafana Popeye dashboard after applying wurst-practices manifests](../../assets/grafana-after.png)

## Configuration notes

| Piece | Notes |
|--------|--------|
| **Spinach** | ConfigMap `popeye-spinach` from [`configmap-spinach.yaml`](configmap-spinach.yaml) — duplicate of repo-root [`spinach.yaml`](../../spinach.yaml) (excludes `kube-*` and `openshift*` namespaces). Edit the example file and re-apply to tune; keep in sync with root if you change both workflows. |
| **Cluster label** | CronJob passes `--cluster-name wurst-lab` so metrics can be distinguished if you run several clusters against one monitoring stack. |
| **Images** | Popeye `v0.22.1`, Prometheus `v2.55.1`, Pushgateway `v1.10.0`, Grafana `11.4.0` (pin as you prefer). |
| **Popeye memory** | CronJob limit is **4Gi** — wide `-A` scans on large/OpenShift clusters often OOM at 1Gi. Raise `limits.memory` in `cronjob-popeye.yaml` further if needed. |
| **OpenShift** | If the Grafana or Prometheus pods fail SCC checks, adjust the `Deployment` security contexts or use a namespace with compatible defaults. |
| **RBAC** | ClusterRole includes **`events` (list/get)** so Job/CronJob linters do not hit **POP-666** (*cannot list resource "events"*). |

## Remove

```bash
kubectl delete -k examples/popeye-prometheus-grafana
# ClusterRole / ClusterRoleBinding names are prefixed ocp-wp-popeye-* and are removed with the manifest set.
```
