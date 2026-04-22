# No identity providers configured (cluster-level)

**Do not apply this file** — the cluster OAuth object is cluster-scoped and shared. Changing it incorrectly can lock administrators out.

## What to inspect

```bash
oc get oauth cluster -o yaml
```

Look for `spec.identityProviders` being empty or only containing `HTPasswd` / bootstrap without enterprise IdP (LDAP, OIDC, GitHub, etc.), depending on your security baseline.

## Why this matters

- **kubeadmin** should be removed after configuring proper IdPs and admin users.
- **Red Hat Insights** / security baselines often flag weak authentication posture when OAuth is misconfigured or IdPs are missing.

## Related

See [kubeadmin-note.md](kubeadmin-note.md).
