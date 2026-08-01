# 5. Templating Deep Dive

Helm templates are Go's `text/template` syntax, extended with the [Sprig
function library](https://masterminds.github.io/sprig/) plus a handful of
Helm-specific functions. This is the single highest-leverage topic in the
whole course — nearly every real-world chart problem is a templating problem.

## 5.1 Basic syntax

```yaml
replicas: {{ .Values.replicaCount }}
name: {{ .Release.Name }}
```

`{{ }}` is an **action**. Anything inside gets evaluated; anything outside is
emitted as literal text. `.` (the "current scope") starts as the **root
context** — the object with `.Values`, `.Release`, `.Chart`, `.Files`,
`.Capabilities` we covered in [04-chart-anatomy.md](04-chart-anatomy.md#47-the-three-built-in-objects-every-template-can-access).

## 5.2 Whitespace control

Templates produce plain text, and YAML is whitespace-sensitive — this trips
up every beginner at least once.

```yaml
metadata:
  labels:
    {{- include "mychart.labels" . | nindent 4 }}
```

- `{{-` trims whitespace/newline **before** the action
- `-}}` trims whitespace/newline **after** the action

Without the `-`, `helm template` output often has blank lines or bad
indentation that breaks YAML parsing. Rule of thumb: use `{{-` at the start
of a line whose only content is a template action, so the blank line it
would otherwise leave behind gets eaten.

## 5.3 Pipelines

Go templates support Unix-style pipes — output of one function feeds into
the next:

```yaml
name: {{ .Release.Name | lower | trunc 63 | trimSuffix "-" }}
```

Read pipelines **left to right**: take `.Release.Name`, lowercase it,
truncate to 63 chars, then trim a trailing `-` if present. This pattern
(`trunc 63 | trimSuffix "-"`) exists because Kubernetes object names are
capped at 63 characters (RFC 1123 DNS label limit) — you'll see it in almost
every generated `_helpers.tpl`.

## 5.4 Conditionals

```yaml
{{- if .Values.ingress.enabled }}
apiVersion: networking.k8s.io/v1
kind: Ingress
...
{{- end }}
```

```yaml
{{- if eq .Values.service.type "LoadBalancer" }}
  # LoadBalancer-specific fields
{{- else if eq .Values.service.type "NodePort" }}
  # NodePort-specific fields
{{- else }}
  # ClusterIP (default)
{{- end }}
```

Comparison functions are **functions**, not infix operators: `eq`, `ne`,
`lt`, `gt`, `le`, `ge`, and boolean `and`, `or`, `not`.

```yaml
{{- if and .Values.autoscaling.enabled (gt (.Values.autoscaling.maxReplicas | int) 1) }}
```

## 5.5 Loops — `range`

```yaml
env:
  {{- range $key, $value := .Values.env }}
  - name: {{ $key }}
    value: {{ $value | quote }}
  {{- end }}
```

`range` over a list:

```yaml
{{- range .Values.ingress.hosts }}
  - host: {{ .host }}
    paths:
      {{- range .paths }}
      - path: {{ .path }}
        pathType: {{ .pathType }}
      {{- end }}
{{- end }}
```

Inside a `range`, `.` is rebound to the current item — you lose access to
the root context unless you capture it first (see next section).

## 5.6 The `$` root-context trap

This is the #1 real-world bug in Helm charts:

```yaml
{{- range .Values.containers }}
name: {{ .name }}
image: {{ .Values.image.repository }}   {{/* BUG: .Values is gone here! */}}
{{- end }}
```

Inside `range`/`with`, `.` no longer refers to the root — it's the loop
item. `$` always refers to the **original root context**, regardless of how
deep you're nested. Fix:

```yaml
{{- range .Values.containers }}
name: {{ .name }}
image: {{ $.Values.image.repository }}
{{- end }}
```

Similarly, capture it explicitly when you need both:

```yaml
{{- $fullName := include "mychart.fullname" . }}
{{- range .Values.services }}
name: {{ $fullName }}-{{ .name }}
{{- end }}
```

## 5.7 `with` — scoping without a loop

```yaml
{{- with .Values.resources }}
resources:
  limits:
    cpu: {{ .limits.cpu }}
    memory: {{ .limits.memory }}
{{- end }}
```

`with` rebinds `.` to `.Values.resources` for its block, and — critically —
**skips the block entirely if the value is empty/nil/false**. This is a
common idiom for "only emit this whole section if it's configured," but
watch out: it has the same `$` root-context trap as `range`.

## 5.8 Named templates (`define` / `include` / `template`)

Defined once (typically in `_helpers.tpl`), called from anywhere:

```yaml
{{- define "mychart.labels" -}}
helm.sh/chart: {{ include "mychart.chart" . }}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}
```

Call it with `include`, which returns a **string** you can pipe further
(most importantly through `nindent` to fix indentation):

```yaml
metadata:
  labels:
    {{- include "mychart.labels" . | nindent 4 }}
```

There's also the built-in `{{ template "name" . }}` — avoid it. Unlike
`include`, `template`'s output can't be piped to other functions (it writes
directly to output), which makes `nindent` impossible. **Always use
`include`, never `template`, in modern charts.**

## 5.9 Useful Sprig functions cheat list

| Function | Example | Purpose |
|---|---|---|
| `default` | `{{ .Values.tag \| default .Chart.AppVersion }}` | Fallback if value is empty |
| `quote` | `{{ .Values.name \| quote }}` | Wrap in double quotes (safe for YAML strings) |
| `nindent N` | `{{ .foo \| nindent 4 }}` | Newline + indent N spaces — the standard way to embed multi-line blocks |
| `indent N` | | Like `nindent` but no leading newline |
| `toYaml` | `{{ .Values.resources \| toYaml \| nindent 8 }}` | Dump an arbitrary values sub-tree as YAML (used for pass-through blocks like `resources`, `nodeSelector`, `tolerations`) |
| `required` | `{{ required "image.repository is required" .Values.image.repository }}` | Fail the render with an error message if the value is missing |
| `b64enc` / `b64dec` | | Base64 encode/decode — for Secret data |
| `printf` | `{{ printf "%s-%s" .Release.Name .Chart.Name }}` | String formatting |
| `trunc` / `trimSuffix` | | String length control (DNS label limits) |
| `upper` / `lower` / `title` | | Case conversion |
| `list` / `dict` | `{{ $l := list "a" "b" "c" }}` | Build ad-hoc lists/maps inside templates |
| `merge` | `{{ merge .Values.override .Values.defaults }}` | Deep-merge two maps |
| `ternary` | `{{ ternary "yes" "no" .Values.enabled }}` | Inline if/else expression |
| `semverCompare` | `{{ semverCompare ">=1.19" .Capabilities.KubeVersion.Version }}` | Version comparisons |

Full reference: https://masterminds.github.io/sprig/

## 5.10 `toYaml` — the escape hatch for pass-through config

Instead of hand-templating every possible field of `resources:`,
`nodeSelector:`, `affinity:`, `tolerations:` — accept them as an arbitrary
blob in `values.yaml` and dump them straight through:

```yaml
# values.yaml
resources:
  limits:
    cpu: 500m
    memory: 512Mi
  requests:
    cpu: 250m
    memory: 256Mi
```

```yaml
# templates/deployment.yaml
resources:
  {{- toYaml .Values.resources | nindent 12 }}
```

This is the standard pattern used by essentially every production chart —
it lets consumers pass any valid Kubernetes field without you having to
template each one individually.

## 5.11 `required` and `fail` — guard rails

```yaml
image: "{{ required "image.repository must be set!" .Values.image.repository }}:{{ .Values.image.tag }}"
```

```yaml
{{- if and .Values.persistence.enabled (not .Values.persistence.storageClass) }}
{{- fail "persistence.enabled is true but persistence.storageClass is not set" }}
{{- end }}
```

Fail fast and loud at render time rather than producing broken YAML that
fails cryptically at `kubectl apply` time.

## 5.12 Debugging templates

```bash
helm template mychart ./mychart --debug            # show computed values + rendered output
helm template mychart ./mychart -s templates/deployment.yaml   # render only one file
helm lint ./mychart                                 # static analysis (see day2/10)
helm install --dry-run=client --debug my-release ./mychart # render + validate, no apply
```

`--debug` on a broken template also prints the exact merged values Helm
computed — invaluable for figuring out *why* a value came out different than
you expected (see [06-values-and-overrides.md](06-values-and-overrides.md) for precedence rules).

---
**Lab time:** [Lab 5 — Templating Exercises](labs/lab05-templating/README.md)

**Next:** [06-values-and-overrides.md](06-values-and-overrides.md)
