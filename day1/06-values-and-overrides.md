# 6. Values & Overrides

## 6.1 Where values can come from

Every install/upgrade merges values from (up to) five sources. **Memorize
this precedence order — lowest to highest priority:**

1. **Chart's own `values.yaml`** (the built-in defaults)
2. **Parent chart's `values.yaml`** for subchart defaults (see [day2/07](../day2/07-dependencies-subcharts.md))
3. **`-f` / `--values` files**, in the order given on the command line — later files win
4. **`--set`, `--set-string`, `--set-json`, `--set-file`** — in the order given, last wins
5. **`--set` beats `-f`, always** — regardless of the order you type them on the
   command line

```bash
helm upgrade myapp ./mychart \
  -f values-common.yaml \
  -f values-prod.yaml \      # values-prod.yaml overrides values-common.yaml
  --set replicaCount=5       # this wins over BOTH files, no matter the flag order
```

This is the single most-asked "why isn't my value taking effect" question —
if a `-f` file value isn't showing up, check whether a `--set` flag
downstream (e.g. in a CI script) is clobbering it.

## 6.2 `--set` syntax

```bash
--set replicaCount=3                        # scalar
--set image.tag=v1.2.3                       # nested key (dot = map traversal)
--set image.pullPolicy=Always,service.port=8080   # multiple, comma-separated
--set 'ingress.hosts[0].host=example.com'     # list index — QUOTE it, zsh globs unquoted [ ]
--set 'nodeSelector.disktype=ssd'             # quote when your shell would otherwise eat special chars
--set-string image.tag=1.0                    # force string type (avoids "1.0" -> float surprises)
--set-file config=./nginx.conf                # value = file's raw contents
--set-json 'resources={"limits":{"cpu":"500m"}}'  # inline JSON for complex structures
```

**Gotcha:** `--set replicaCount=1.0` gets parsed as a *number*. If your
template does `{{ .Values.replicaCount }}` expecting a clean integer in a
YAML `int` field, watch for float artifacts. When in doubt for anything
that isn't obviously numeric/boolean, use `--set-string` or put it in a
values file instead (YAML's own type inference is usually more predictable
than shell-quoted `--set`).

## 6.3 Designing a good `values.yaml`

Treat `values.yaml` as a **public API contract** — once people depend on a
key's name and shape, changing it is a breaking change for every consumer.

Conventions used across virtually all well-written charts (this is exactly
what `helm create`'s scaffold follows):

```yaml
# Group related settings under a namespaced key
image:
  repository: myorg/myapp
  tag: ""              # empty -> template defaults to .Chart.AppVersion
  pullPolicy: IfNotPresent

# Booleans gate whole features/resources
ingress:
  enabled: false
  className: "nginx"
  hosts:
    - host: chart-example.local
      paths:
        - path: /
          pathType: ImplementationSpecific

# Free-form passthrough blocks stay as raw maps (see toYaml pattern, 05.10)
resources: {}
nodeSelector: {}
tolerations: []
affinity: {}

# Never bake environment-specific values (real hostnames, prod DB URLs) into
# the chart's own values.yaml — those belong in per-environment override files.
```

Design rules:

- **Every optional resource gets an `enabled: false` gate** (Ingress, HPA,
  ServiceAccount, PDB, NetworkPolicy...) — don't force every consumer to want
  every feature.
- **Namespace related keys** (`image.*`, `service.*`, `ingress.*`) rather
  than a flat list of 40 top-level keys.
- **Sensible, safe-by-default values** — a chart installed with zero
  overrides should still work (small footprint, ClusterIP not
  LoadBalancer, no hardcoded secrets).
- **Document every key** with a comment — `helm show values` is often the
  *only* documentation a consumer reads.

## 6.4 Multi-environment strategy: layered values files

The standard pattern for `dev`/`staging`/`prod`:

```
values.yaml            # chart defaults — safe, minimal, works out of the box
values-dev.yaml         # small overrides: lower replicas, debug flags on
values-staging.yaml     # staging-specific hostnames, moderate resources
values-prod.yaml        # production hostnames, HA replica counts, resource limits
```

```bash
# dev
helm upgrade --install myapp ./mychart -f values.yaml -f values-dev.yaml

# prod
helm upgrade --install myapp ./mychart -f values.yaml -f values-prod.yaml
```

Keep environment files **small** — only the keys that actually differ. If
`values-prod.yaml` duplicates 90% of `values.yaml`, your base defaults are
probably wrong, or you're not layering correctly.

```yaml
# values-prod.yaml — a GOOD example: small, only the deltas
replicaCount: 5
image:
  tag: "1.4.2"
ingress:
  enabled: true
  hosts:
    - host: app.prod.example.com
resources:
  requests: { cpu: 500m, memory: 512Mi }
  limits:   { cpu: "1",  memory: 1Gi }
```

We'll build exactly this layering in [Lab 6](labs/lab06-values-overrides/README.md)
and go further with **Helmfile** in [Project 2](../projects/project02-multienv-helmfile/README.md).

## 6.5 `global` values — sharing config across parent + subcharts

Any key under a special `global:` block is visible, unmodified, to **every
subchart** as well as the parent — this is the one exception to normal chart
scoping. Covered in depth in [day2/07-dependencies-subcharts.md](../day2/07-dependencies-subcharts.md), but the shape:

```yaml
# parent chart's values.yaml
global:
  imageRegistry: registry.example.com
  environment: production

postgresql:          # subchart-specific overrides, namespaced under the subchart's name
  auth:
    database: myapp
```

Every subchart can read `.Values.global.imageRegistry` regardless of its own
values schema — used for things like a shared image pull secret name or
environment label that every chart in the umbrella needs.

## 6.6 Validating values: `values.schema.json`

A chart directory can include a JSON Schema file that Helm validates
user-supplied values against **before** rendering:

```json
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "type": "object",
  "required": ["image"],
  "properties": {
    "replicaCount": { "type": "integer", "minimum": 1 },
    "image": {
      "type": "object",
      "required": ["repository"],
      "properties": {
        "repository": { "type": "string" },
        "tag": { "type": "string" }
      }
    },
    "service": {
      "type": "object",
      "properties": {
        "type": { "type": "string", "enum": ["ClusterIP", "NodePort", "LoadBalancer"] }
      }
    }
  }
}
```

```bash
helm install myapp ./mychart --set service.type=Bogus
# Error: values don't meet the specifications of the schema(s)
# - service.type: service.type must be one of the following: "ClusterIP", "NodePort", "LoadBalancer"
```

This turns "typo in a `--set` flag" from a silent bad deploy into an
immediate, readable error — use it for any chart with more than a handful of
consumers.

## 6.7 Inspecting merged values

```bash
helm show values bitnami/nginx                       # a chart's raw defaults (before your overrides)
helm get values my-release                            # what was actually supplied at install/upgrade time
helm get values my-release --all                       # supplied values MERGED with chart defaults (full picture)
helm template ./mychart -f values-prod.yaml --debug     # see the fully merged values + rendered output
```

---
**Lab time:** [Lab 6 — Multi-Environment Values](labs/lab06-values-overrides/README.md)

**Day 1 complete.** Continue to [Day 2 Agenda](../day2/00-agenda.md).
