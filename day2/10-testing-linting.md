# 10. Testing & Linting Charts

A layered testing strategy for charts, cheapest/fastest checks first —
run all of these in CI before a chart is ever installed anywhere real.

## 10.1 Layer 1 — `helm lint`

Static analysis of chart structure: required fields present, valid YAML,
common anti-patterns.

```bash
helm lint ./mychart
helm lint ./mychart --with-subcharts
helm lint ./mychart -f values-prod.yaml   # lint AS RENDERED with specific values
helm lint ./mychart --strict               # turn warnings into failures (use in CI)
```

`lint` catches: missing `Chart.yaml` fields, malformed YAML, template
functions given the wrong argument types, deprecated API usage in some
cases. It does **not** catch: logic bugs that only manifest with certain
value combinations (it typically lints against default values only, unless
you pass `-f`), or whether the resulting resources are actually valid
against a real Kubernetes API schema.

## 10.2 Layer 2 — `helm template` + a schema validator

`helm lint` doesn't fully validate the *rendered* Kubernetes manifests
against the Kubernetes API schema (wrong field names, wrong types, etc. can
slip through). Pipe the rendered output into a dedicated validator:

```bash
helm template ./mychart | kubeconform -strict -summary
# or, for a specific target Kubernetes version's schema:
helm template ./mychart | kubeconform -kubernetes-version 1.29.0 -strict
```

[`kubeconform`](https://github.com/yannh/kubeconform) checks every rendered
resource against the real Kubernetes OpenAPI schema — this catches
mistakes like `replica:` instead of `replicas:`, or a field that exists in
`v1` but was removed in the API version you're targeting.

Render with **every values file combination you actually ship** — a bug
that only appears under `values-prod.yaml` won't show up if you only ever
lint against defaults:

```bash
for f in values-dev.yaml values-staging.yaml values-prod.yaml; do
  echo "=== $f ==="
  helm template ./mychart -f values.yaml -f "$f" | kubeconform -strict
done
```

## 10.3 Layer 3 — `helm install --dry-run` (server-side validation)

Unlike `helm template` (pure client-side), a dry-run install actually talks
to the Kubernetes API server for **server-side validation** — this catches
things client-side rendering can't, like admission webhook rejections,
CRD schema mismatches, or namespace-level resource quota conflicts:

```bash
helm install myapp ./mychart --dry-run=client --debug
# Even more accurate — actually validates against the API server (Helm 3.13+ and Helm 4):
helm install myapp ./mychart --dry-run=server
```

(Older Helm 3 also accepts a bare `--dry-run` as an alias for `--dry-run=client`; Helm 4 prints a deprecation warning if you omit the value, so get in the habit of always writing it explicitly.)

Requires a real (or realistic staging) cluster — use this as your final
pre-merge or pre-deploy gate, not your fast inner-loop check.

## 10.4 Layer 4 — `helm unittest` (the `helm-unittest` plugin)

Everything above validates *structure*. It doesn't assert "if I set
`replicaCount: 5`, I actually get 5 replicas" or "if `ingress.enabled` is
false, no Ingress resource is rendered at all." For that, write real unit
tests against template output:

```bash
helm plugin install https://github.com/helm-unittest/helm-unittest
```

```yaml
# tests/deployment_test.yaml
suite: test deployment
templates:
  - templates/deployment.yaml
tests:
  - it: should set replica count from values
    set:
      replicaCount: 5
    asserts:
      - equal:
          path: spec.replicas
          value: 5

  - it: should default to 1 replica
    asserts:
      - equal:
          path: spec.replicas
          value: 1

  - it: should not render ingress when disabled
    template: templates/ingress.yaml
    set:
      ingress.enabled: false
    asserts:
      - hasDocuments:
          count: 0
```

```bash
helm unittest ./mychart
```

This is genuine unit testing — fast (no cluster), deterministic, and the
right place to pin down template *logic*, especially your `if`/`range`
conditionals and named-template output. Treat any nontrivial `_helpers.tpl`
function or conditional block as something that deserves a test case here.

## 10.5 Layer 5 — `helm test` (post-install smoke tests, in-cluster)

Different from `helm unittest` — this runs a **real Job/Pod against a real,
already-installed release**, checking runtime behavior, not template output.
Declared as a hook (see [08-hooks.md §8.3](08-hooks.md#83-hook-types)):

```yaml
# templates/tests/test-connection.yaml
apiVersion: v1
kind: Pod
metadata:
  name: {{ include "webshop.fullname" . }}-test-connection
  annotations:
    "helm.sh/hook": test
spec:
  containers:
    - name: wget
      image: busybox
      command: ["wget"]
      args: ["{{ include "webshop.fullname" . }}:{{ .Values.service.port }}"]
  restartPolicy: Never
```

```bash
helm install myapp ./mychart --wait
helm test myapp
# Pod is created, Helm waits for it to complete, reports pass/fail, exit code reflects result
```

Use `helm test` for genuine runtime smoke tests post-deploy (can the app
actually serve a request, can it reach the DB) — this is what you'd wire
into a CI/CD pipeline's post-deploy verification step (see [12-cicd-gitops.md](12-cicd-gitops.md)).

## 10.6 Putting it together — a CI lint/test stage

```bash
#!/usr/bin/env bash
set -euo pipefail

helm dependency build ./mychart
helm lint ./mychart --strict
helm unittest ./mychart

for values in values-dev.yaml values-staging.yaml values-prod.yaml; do
  helm template ./mychart -f "./mychart/$values" | kubeconform -strict -summary
done

echo "All chart checks passed."
```

This exact script (extended) becomes the `lint-and-test` job in
[Lab 12's CI/CD pipeline](labs/lab12-cicd-pipeline/README.md) and [Project 3](../projects/project03-cicd-gitops/README.md).

---
**Lab time:** [Lab 10 — Write Chart Tests](labs/lab10-testing-linting/README.md)

**Next:** [11-packaging-publishing.md](11-packaging-publishing.md)
