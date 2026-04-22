# kubeadmin still enabled

The **`kubeadmin`** user exists while its credential Secret is present in `kube-system`.

## Check

```bash
oc get secret kubeadmin -n kube-system
```

If the Secret exists, the kubeadmin login path is still available until you remove the Secret **after** establishing other cluster-admin-capable identities.

## Remediation (when ready)

1. Ensure at least one dedicated admin user or group has `cluster-admin` (or equivalent).
2. Delete the Secret: `oc delete secret kubeadmin -n kube-system`

## Tooling

- **Red Hat Insights** and security guidance typically recommend removing kubeadmin in production.
- This repo does **not** ship a manifest to create kubeadmin; it is created by the installer.
