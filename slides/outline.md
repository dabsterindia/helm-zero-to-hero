# Slide Deck Outline

A slide-per-bullet outline you can drop into Keynote/Google Slides/Reveal.js.
Each section maps 1:1 to a lecture file — pull the code examples directly
from there rather than retyping them, and keep code slides to what fits
without shrinking past ~18pt.

## Day 1

### Section 0 — Kickoff (2 slides)
- Title + agenda for the 2 days
- "You already know K8s — here's what Helm adds on top" (one sentence per pain point from [01 §1.1](../day1/01-introduction-to-helm.md#11-the-problem-raw-kubernetes-manifests-dont-scale))

### Section 1 — Introduction to Helm ([01](../day1/01-introduction-to-helm.md)) (6 slides)
1. The problem: 5 pain points of raw manifests
2. Chart / Release / Repository — the 3 core concepts (use the diagram from §1.2)
3. What `helm install`/`upgrade` actually does (render → diff → apply & record)
4. Helm vs kubectl vs Kustomize (table from §1.3)
5. Helm 2 vs Helm 3 — Tiller removal (the one slide people always ask about)
6. Note on Helm 4 — small flag renames, same architecture

### Section 2 — Install & Setup ([02](../day1/02-installation-setup.md)) (2 slides)
1. Install commands per OS
2. `helm repo add` / `search` — live demo, no slide needed beyond a terminal cue

### Section 3 — Helm Basics ([03](../day1/03-helm-basics.md)) (5 slides)
1. `install` anatomy + key flags
2. `upgrade` + 3-way merge
3. `history` + `rollback` (show a sample `helm history` output)
4. `--wait`/`--atomic` — why these matter in CI
5. Command reference recap (from §3.7)

### Section 4 — Chart Anatomy ([04](../day1/04-chart-anatomy.md)) (6 slides)
1. `helm create` scaffold tree (the directory diagram from §4.1)
2. `Chart.yaml` walkthrough — `version` vs `appVersion` (the #1 confusion)
3. `values.yaml` as public API
4. A minimal `templates/deployment.yaml`, annotated
5. `_helpers.tpl` + `NOTES.txt`
6. The 6 built-in objects table (§4.7)

### Section 5 — Templating Deep Dive ([05](../day1/05-templating-deep-dive.md)) (8 slides)
1. `{{ }}` + whitespace control (`{{-`/`-}}`) — show broken vs fixed indentation
2. Pipelines
3. Conditionals (`if`/`eq`/`and`/`or`)
4. `range` over maps and lists
5. **The `$` root-context trap** — dedicate a full slide, this is the #1 real bug
6. `with` scoping
7. Named templates: `define`/`include` (never `template`)
8. `toYaml`/`required`/`fail` — the escape hatches

### Section 6 — Values & Overrides ([06](../day1/06-values-and-overrides.md)) (5 slides)
1. Precedence order (the 5-source list — this WILL be asked about later)
2. `--set` syntax + the type-coercion gotcha
3. Designing a good `values.yaml` (gate-with-`enabled`, namespaced keys)
4. Layered values files: `values.yaml` + `values-{env}.yaml`
5. `global` values + `values.schema.json`

## Day 2

### Section 7 — Dependencies & Subcharts ([07](../day2/07-dependencies-subcharts.md)) (6 slides)
1. Why compose charts (one big chart vs umbrella chart)
2. `Chart.yaml` dependencies block, `helm dependency update`
3. Values scoping — parent sets `subchartname.key`
4. `global` values across subcharts
5. `condition`/`tags` toggle diagram
6. Library charts (brief)

### Section 8 — Hooks ([08](../day2/08-hooks.md)) (5 slides)
1. What problem hooks solve (migration Job motivating example)
2. Hook types table
3. Weights + delete policy — the pre-upgrade migration pattern (§8.8), full YAML on one slide
4. What happens on hook failure (+ `--atomic` interaction)
5. Hooks vs normal resources — caveats

### Section 9 — Repositories & OCI ([09](../day2/09-repositories-oci.md)) (4 slides)
1. Classic repo vs OCI — comparison table
2. `index.yaml` mechanics
3. OCI push/pull commands
4. Artifact Hub for discovery

### Section 10 — Testing & Linting ([10](../day2/10-testing-linting.md)) (5 slides)
1. The 5 layers, cheapest to most expensive (one summary slide)
2. `helm lint` + `kubeconform`
3. `helm unittest` — a real test YAML on screen
4. `helm test` — runtime smoke test hook
5. Putting it together: a CI lint/test stage script

### Section 11 — Packaging & Publishing ([11](../day2/11-packaging-publishing.md)) (4 slides)
1. Semver discipline table (patch/minor/major)
2. `helm package` + `.helmignore`
3. Publish to classic repo vs OCI (side by side commands)
4. A CI publish job (GitHub Actions snippet)

### Section 12 — CI/CD & GitOps ([12](../day2/12-cicd-gitops.md)) (6 slides)
1. Push-based vs GitOps — comparison table (this is the "aha" slide)
2. Push-based pipeline YAML walkthrough
3. Argo CD `Application` YAML walkthrough
4. Flux `HelmRelease` YAML walkthrough (brief)
5. Where Kustomize fits in either model
6. Image tag handoff — how a new build becomes a new release

### Section 13 — Best Practices & Security ([13](../day2/13-best-practices-security.md)) (3 slides)
1. Secrets management options table
2. RBAC / resource limits / pod security defaults
3. The chart review checklist (§13.9) — leave this one on screen while Q&A happens

### Closing (2 slides)
1. Learning outcomes recap (from the main [README](../README.md))
2. Capstone projects — which one to start with, and the cheatsheet/further-reading pointers
