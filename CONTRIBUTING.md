# Contributing to Wurst Practices

Thank you for your interest in contributing! This project collects intentionally
unsafe Kubernetes/OpenShift manifests for testing policy tools, so contributions
follow a slightly unusual pattern: every manifest should be **deliberately bad**.

## How to contribute

1. **Open an issue** describing the anti-pattern you want to add and which tool(s)
   should detect it (kube-linter, Popeye, Insights/DVO).
2. **Fork the repo** and create a feature branch from `main`.
3. **Add your manifest** following the conventions below.
4. **Open a pull request** referencing the issue.

## Manifest conventions

- Place the file in the appropriate `manifests/NN-*` folder (or propose a new one).
- Follow kebab-case naming: `<short-description>-<kind>.yaml`.
- Prefix object names with `wp-` and namespaces with `ocp-wp-`.
- Add required labels (`app`, `wurst-practices/component`) and annotations
  (`wurst-practices/triggers`).
- Start the file with a `# Triggers:` comment.
- Include baseline `resources` unless testing missing resources.
- Use `registry.access.redhat.com/ubi9/ubi-minimal:9.4` with
  `command: ["sleep", "infinity"]` unless a different image is needed.
- Update the bad-practices table in `README.md`.
- If needed, add a namespace in `manifests/00-namespaces/namespaces.yaml`.

See `AGENTS.md` for full details on labeling, defaults, and ordering.

## Running checks locally

```bash
# Static analysis (no cluster needed)
make lint

# Apply manifests to a lab cluster
make apply

# Live cluster scan
make popeye
```

## Code style

- YAML: 2-space indentation, no trailing whitespace.
- Bash scripts: `set -euo pipefail`, compatible with both `oc` and `kubectl`.
- Markdown: one sentence per line where practical.

## Reporting issues

Use **GitHub Issues** on this repository for bugs, questions, or new anti-pattern ideas.

## Code of Conduct

This project follows the [Contributor Covenant](CODE_OF_CONDUCT.md). Please read
it before participating.

## License

By contributing, you agree that your contributions will be licensed under the
[Apache License 2.0](LICENSE).
