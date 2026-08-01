# 4. Anatomy of a Chart

## 4.1 Scaffold one and look

The fastest way to learn chart layout is to generate the default scaffold and
read it:

```bash
helm create mychart
```

```
mychart/
├── Chart.yaml            # chart metadata: name, version, appVersion, deps
├── values.yaml            # default configuration values
├── values.schema.json     # (optional) JSON Schema to validate values against
├── charts/                 # subcharts / dependencies land here (vendored .tgz or dirs)
├── templates/               # Go-templated Kubernetes manifests — the heart of the chart
│   ├── NOTES.txt             # printed after install/upgrade
│   ├── _helpers.tpl           # reusable named template snippets (no output of its own)
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── serviceaccount.yaml
│   ├── ingress.yaml
│   ├── hpa.yaml
│   ├── tests/
│   │   └── test-connection.yaml   # helm test hook (see day2)
│   └── _...
└── .helmignore              # patterns excluded when packaging (like .gitignore)
```

## 4.2 `Chart.yaml` — the metadata file

```yaml
apiVersion: v2                 # v2 = Helm 3 chart format (always use v2 for new charts)
name: mychart
description: A Helm chart for Kubernetes
type: application               # "application" (deployable) or "library" (helper-only, no output)
version: 0.1.0                  # CHART version — bump this every time chart content changes
appVersion: "1.16.0"            # the version of the app/image this chart deploys (informational)
dependencies:                    # subcharts this chart depends on (see day2/07)
  - name: postgresql
    version: "13.x.x"
    repository: "https://charts.bitnami.com/bitnami"
    condition: postgresql.enabled
keywords: [web, app]
maintainers:
  - name: Platform Team
    email: platform@example.com
icon: https://example.com/icon.png
```

**`version` vs `appVersion` — the #1 beginner confusion:**

- `version` = the chart's own semver. Bump it whenever you change *any*
  template or default value, even if the app itself didn't change.
- `appVersion` = a free-text label for the underlying application version
  (e.g. the Docker image tag family). It does **not** have to be semver and
  Helm does not enforce or compare it — it's informational, shown in `helm
  list`.

A chart at `version: 2.3.0` might deploy `appVersion: "1.16.0"` of nginx. Two
completely independent axes.

## 4.3 `values.yaml` — the default configuration surface

```yaml
replicaCount: 1

image:
  repository: nginx
  pullPolicy: IfNotPresent
  tag: ""          # "" -> template falls back to .Chart.AppVersion

service:
  type: ClusterIP
  port: 80

resources: {}
autoscaling:
  enabled: false
```

This is the **public API of your chart**. Anyone installing it can override
any of these keys. Design it deliberately — see [06-values-and-overrides.md](06-values-and-overrides.md)
for structuring conventions.

## 4.4 `templates/` — where YAML meets Go templates

Every `.yaml` file under `templates/` is run through Go's `text/template`
engine, with the chart's merged values available as context. A minimal
Deployment template:

```yaml
# templates/deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "mychart.fullname" . }}
  labels:
    {{- include "mychart.labels" . | nindent 4 }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      {{- include "mychart.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "mychart.selectorLabels" . | nindent 8 }}
    spec:
      containers:
        - name: {{ .Chart.Name }}
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag | default .Chart.AppVersion }}"
          ports:
            - containerPort: 80
```

We dissect `{{ }}` syntax fully in [05-templating-deep-dive.md](05-templating-deep-dive.md). For now,
know: **`templates/` is not static YAML** — it's a text template that
*produces* YAML once rendered against values.

## 4.5 `_helpers.tpl` — shared, reusable snippets

Files prefixed with `_` are not rendered into standalone manifests
themselves; they define **named templates** (like functions) that other
templates call with `include`:

```
# templates/_helpers.tpl
{{- define "mychart.fullname" -}}
{{- printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
```

This is how you avoid repeating the same "compute the resource name" or
"compute standard labels" logic in every single template file.

## 4.6 `NOTES.txt` — post-install/upgrade instructions

Also templated, printed to the terminal after `helm install`/`upgrade`
succeeds — this is where you tell the user how to actually reach the thing
they just deployed:

```
# templates/NOTES.txt
1. Get the application URL by running:
{{- if .Values.ingress.enabled }}
  http://{{ (index .Values.ingress.hosts 0).host }}
{{- else if eq .Values.service.type "NodePort" }}
  export NODE_PORT=$(kubectl get svc {{ include "mychart.fullname" . }} -o jsonpath="{.spec.ports[0].nodePort}")
  echo http://localhost:$NODE_PORT
{{- end }}
```

## 4.7 The three built-in objects every template can access

| Object | Contains |
|---|---|
| `.Values` | Merged values (defaults + `-f` files + `--set`, see [06](06-values-and-overrides.md)) |
| `.Release` | `.Release.Name`, `.Release.Namespace`, `.Release.IsUpgrade`, `.Release.Revision`, ... |
| `.Chart` | Contents of `Chart.yaml` — `.Chart.Name`, `.Chart.Version`, `.Chart.AppVersion` |
| `.Files` | Access to non-template files in the chart (e.g. embed a config file's raw contents) |
| `.Capabilities` | Info about the target cluster: API versions available, Kubernetes version |
| `.Template` | The current template file's name/path — useful in error messages |

## 4.8 Rendering locally — your fastest feedback loop

You do **not** need a cluster to see what a chart produces:

```bash
helm template mychart ./mychart                 # render with default values
helm template mychart ./mychart -f dev.yaml      # render with overrides
helm template mychart ./mychart --debug          # render + show computed values
```

`helm template` is pure client-side rendering — no API server calls at all.
Make this your default "did I write the template right" check before ever
running `install`/`upgrade`.

---
**Lab time:**
- [Lab 3 — Explore a Public Chart's Source](labs/lab03-explore-public-chart/README.md)
- [Lab 4 — Build Your First Chart From Scratch](labs/lab04-build-custom-chart/README.md)

**Next:** [05-templating-deep-dive.md](05-templating-deep-dive.md)
