# AGENTS.md

<!-- keel:start - DO NOT EDIT between these markers -->
## Rules

| Rule | Globs | Always Apply |
|------|-------|--------------|
| agent-behavior | `["**/*"]` | true |
| base | `["**/*"]` | true |
| scaffolding | `["**/*"]` | true |
| kubernetes | `["**/manifests/**/*.yaml", "**/k8s/**/*.yaml", "**/deploy/**/*.yaml", "**/templates/**/*.yaml", "**/base/**/*.yaml", "**/overlays/**/*.yaml"]` | false |
| markdown | `["**/*.md"]` | false |
| yaml | `["**/*.yaml", "**/*.yml"]` | false |

## Rule Details

### agent-behavior
- **Description:** Universal behavioral safety rules for AI agents interacting with live systems
- **Globs:** `["**/*"]`
- **File:** `.agents/rules/keel/agent-behavior.md`

### base
- **Description:** Global coding standards that apply to all files and languages
- **Globs:** `["**/*"]`
- **File:** `.agents/rules/keel/base.md`

### scaffolding
- **Description:** Interactive guidance for essential project scaffolding files
- **Globs:** `["**/*"]`
- **File:** `.agents/rules/keel/scaffolding.md`

### kubernetes
- **Description:** Kubernetes manifest and workload conventions
- **Globs:** `["**/manifests/**/*.yaml", "**/k8s/**/*.yaml", "**/deploy/**/*.yaml", "**/templates/**/*.yaml", "**/base/**/*.yaml", "**/overlays/**/*.yaml"]`
- **File:** `.agents/rules/keel/kubernetes.md`

### markdown
- **Description:** Markdown writing conventions for .md files
- **Globs:** `["**/*.md"]`
- **File:** `.agents/rules/keel/markdown.md`

### yaml
- **Description:** YAML formatting and structure conventions
- **Globs:** `["**/*.yaml", "**/*.yml"]`
- **File:** `.agents/rules/keel/yaml.md`
<!-- keel:end -->
