# Security policy

## Supported versions

This repository ships **example Kubernetes/OpenShift YAML manifests** for testing
and education. There are no versioned releases in the traditional sense; `main`
is the current line. Treat all content as **non-production** and unsafe to deploy
outside a disposable lab environment.

## Reporting a vulnerability

If you believe you have found a **security issue in this repository** (for example,
accidental exposure of secrets, or a pattern that could harm users if copied),
please report it responsibly:

1. **Prefer:** [GitHub Security Advisories](https://docs.github.com/en/code-security/security-advisories/about-github-security-advisories)
   for this repository (if enabled), or
2. **Otherwise:** Open a **private** discussion with the maintainers (for example,
   via GitHub contact options on the maintainer profile) rather than filing a
   public issue that could widen exposure.

Please include enough detail to reproduce or understand the issue (paths, commit
if relevant, and impact).

## What to expect

Maintainers will acknowledge receipt as soon as practical and coordinate a fix
or documentation update. This is a volunteer-maintained project; timelines are
best-effort.

## Scope

- **In scope:** Problems with this repo’s files, scripts, or documentation that
  could lead to misuse or unintended harm.
- **Out of scope:** Findings in clusters you scanned with Popeye/kube-linter,
  vulnerabilities in third-party images referenced by example manifests, or
  general Kubernetes/OpenShift platform issues (report those to your vendor or
  upstream).
