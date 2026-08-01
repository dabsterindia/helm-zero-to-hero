# 7. Dependencies & Subcharts

## 7.1 Why compose charts

Real applications are rarely one Deployment. A typical stack: a web
frontend, an API backend, a database, maybe Redis for caching. You have two
options:

1. **One big chart** with all resources for all components in one
   `templates/` directory — works for small, tightly-coupled stacks, gets
   unwieldy fast.
2. **An umbrella chart** that declares other charts as **dependencies**
   (subcharts) — each component is independently versioned, reusable, and
   testable, composed together by a thin parent chart.

Option 2 is the standard approach for anything beyond a single service, and
it's exactly how you'd reuse a battle-tested chart like Bitnami's
`postgresql` instead of writing your own StatefulSet from scratch.

## 7.2 Declaring dependencies

```yaml
# Chart.yaml (parent/umbrella chart)
apiVersion: v2
name: webshop
version: 1.0.0
dependencies:
  - name: postgresql
    version: "13.x.x"                              # semver RANGE, not exact pin (usually)
    repository: "https://charts.bitnami.com/bitnami"
    condition: postgresql.enabled                    # only install if this values key is true
  - name: redis
    version: "18.x.x"
    repository: "https://charts.bitnami.com/bitnami"
    condition: redis.enabled
    tags:
      - caching
  - name: backend                                    # a LOCAL subchart, lives in charts/backend/
    version: "0.1.0"
    repository: "file://../backend"
```

Fetch them:

```bash
helm dependency update      # downloads deps into charts/ as .tgz, writes Chart.lock
helm dependency build       # re-downloads from Chart.lock (use in CI — reproducible)
helm dependency list        # show status: are deps present? up to date?
```

After `dependency update`, your chart directory looks like:

```
webshop/
├── Chart.yaml
├── Chart.lock            # pinned exact versions resolved from the semver ranges above
├── values.yaml
├── charts/
│   ├── postgresql-13.2.5.tgz     # vendored dependency archives
│   └── redis-18.4.0.tgz
└── templates/
```

**Commit `Chart.lock`** to version control (same philosophy as
`package-lock.json`/`Gemfile.lock`) — it's what makes `helm dependency
build` reproducible across machines/CI runs. Whether you commit the `.tgz`
files themselves under `charts/` is a team choice — vendoring them makes
installs work offline/without network access to the dependency repos, at
the cost of repo size.

## 7.3 Local subcharts (no external repo needed)

For components you own and version alongside the umbrella chart, skip the
repository URL entirely — just place the subchart directory under `charts/`:

```
webshop/
├── Chart.yaml
├── values.yaml
├── charts/
│   ├── frontend/       # a full, independent chart
│   │   ├── Chart.yaml
│   │   ├── values.yaml
│   │   └── templates/
│   └── backend/
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/
```

No `helm dependency update` needed for these — Helm automatically picks up
any chart directory under `charts/`.

## 7.4 Values scoping: how the parent configures subcharts

The parent's `values.yaml` sets subchart values **under a key matching the
subchart's name**:

```yaml
# webshop/values.yaml (parent)
postgresql:
  enabled: true
  auth:
    database: webshop
    username: webshop_app
  primary:
    persistence:
      size: 10Gi

redis:
  enabled: false

backend:
  replicaCount: 3
  image:
    tag: "2.1.0"
```

Inside the `postgresql` subchart's own templates, `.Values.auth.database`
resolves correctly — Helm strips the `postgresql:` prefix when it hands
values down into that subchart's rendering context. From the subchart's
point of view, it just sees its own values namespace; it has no idea it's
nested inside `webshop`.

Override a deeply nested subchart value from the CLI:

```bash
helm upgrade webshop . --set postgresql.auth.database=webshop_staging
```

## 7.5 `global` values — the one thing shared across every level

```yaml
# parent values.yaml
global:
  imageRegistry: registry.example.com
  imagePullSecrets:
    - name: regcred
```

Every subchart — no matter how deeply nested — can read
`.Values.global.imageRegistry` directly, without the parent needing to
thread it through each subchart's own namespaced key individually. Use
`global` sparingly, for things that are genuinely cross-cutting (shared
registry, shared environment label, shared pull secret) — not as a general
escape hatch, or you lose the benefit of each subchart having an
independent, self-contained values contract.

## 7.6 `condition` and `tags` — turning dependencies on/off

```yaml
dependencies:
  - name: redis
    condition: redis.enabled     # boolean at Values.redis.enabled gates this dependency entirely
    tags:
      - caching                   # group multiple deps under one on/off switch
  - name: memcached
    tags:
      - caching
```

```yaml
# values.yaml
tags:
  caching: false    # turns OFF both redis AND memcached in one flag
redis:
  enabled: true      # condition on a SPECIFIC dependency overrides the tag for just that one
```

`condition` (per-dependency, most common) and `tags` (grouped) both let you
ship an umbrella chart where consumers toggle entire components without
touching templates — e.g. "use our managed RDS in prod, so disable the
bundled `postgresql` subchart there."

## 7.7 Library charts — sharing template snippets, not resources

A special dependency `type: library` (set in the *subchart's own*
`Chart.yaml`) produces **no Kubernetes resources of its own** — it only
exports named templates (`define`/`include`) for other charts to consume.
Useful for sharing a `_helpers.tpl`-style label/naming convention across many
independently-versioned charts in an organization, instead of copy-pasting
the same helpers into every chart.

```yaml
# common/Chart.yaml
apiVersion: v2
name: common
type: library
version: 1.0.0
```

```yaml
# consumer chart's Chart.yaml
dependencies:
  - name: common
    version: "1.x.x"
    repository: "https://charts.example.com/library"
```

```yaml
# consumer's templates/deployment.yaml
labels:
  {{- include "common.labels.standard" . | nindent 4 }}
```

## 7.8 Rendering and debugging umbrella charts

```bash
helm dependency update .
helm template webshop . --debug              # renders parent + ALL subcharts together
helm template webshop . -s charts/postgresql  # render only one subchart's output
helm lint . --with-subcharts                  # lint parent AND every subchart
```

A common gotcha: if a subchart's template errors, the error message
includes the subchart's chart name — read it carefully, it's easy to assume
the bug is in the parent when it's actually three levels down in a vendored
dependency.

---
**Lab time:** [Lab 7 — Build an Umbrella Chart](labs/lab07-subcharts/README.md)

**Next:** [08-hooks.md](08-hooks.md)
