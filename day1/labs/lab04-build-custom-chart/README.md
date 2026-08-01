# Lab 4 — Build Your First Chart From Scratch

**Goal:** write a real, working chart by hand (not `helm create`'s scaffold)
so you understand every line, then install it against your cluster.

**Time:** ~45 min

You'll build `mychart` — a simple web app chart with a Deployment, a
Service, an optional Ingress, and a ConfigMap for app config, fully driven
by `values.yaml`.

## Setup

```bash
cd day1/labs/lab04-build-custom-chart/starter/mychart
find . -type f | sort
```

The starter has `Chart.yaml` and `values.yaml` already filled in. Your job is
to complete the templates marked `# TODO` in:

- `templates/_helpers.tpl`
- `templates/deployment.yaml`
- `templates/service.yaml`
- `templates/configmap.yaml`
- `templates/ingress.yaml`
- `templates/NOTES.txt`

## Task 1 — `_helpers.tpl`

Define three named templates:

1. `mychart.fullname` — `<release-name>-<chart-name>`, lowercased, truncated
   to 63 chars, no trailing `-`
2. `mychart.labels` — standard Kubernetes recommended labels
   (`app.kubernetes.io/name`, `app.kubernetes.io/instance`,
   `app.kubernetes.io/managed-by`, `helm.sh/chart`)
3. `mychart.selectorLabels` — the minimal subset of labels safe to use in a
   Service/Deployment **selector** (name + instance only — selector labels
   must never change across upgrades, so keep `helm.sh/chart` etc. out of it)

If you get stuck, re-read [04-chart-anatomy.md §4.5](../../04-chart-anatomy.md#45-_helperstpl--shared-reusable-snippets) and
[05-templating-deep-dive.md §5.8](../../05-templating-deep-dive.md#58-named-templates-define--include--template).

## Task 2 — `deployment.yaml`

Requirements:

- `replicas` comes from `.Values.replicaCount`
- Container image is `"{{ .Values.image.repository }}:{{ tag }}"` where tag
  falls back to `.Chart.AppVersion` if `.Values.image.tag` is empty
- Container exposes `.Values.service.port` via `containerPort`
- `resources` block is a straight `toYaml` passthrough of `.Values.resources`
- Mount the ConfigMap from Task 3 as a volume at `/etc/mychart/config`
- Use your `mychart.labels` / `mychart.selectorLabels` helpers — don't
  hand-write labels inline

## Task 3 — `configmap.yaml`

- Name it using `mychart.fullname`
- Put `.Values.appConfig` (a free-form map in `values.yaml`) into `data`,
  rendered as YAML text under a single key `app.yaml` (use `toYaml`)

## Task 4 — `service.yaml`

- `type` from `.Values.service.type`
- `port` and `targetPort` from `.Values.service.port`
- selector uses `mychart.selectorLabels`

## Task 5 — `ingress.yaml`

- Entire resource wrapped in `{{- if .Values.ingress.enabled }}`
- Loop over `.Values.ingress.hosts` to build `rules`
- Use `apiVersion: networking.k8s.io/v1`

## Task 6 — `NOTES.txt`

Print the correct instructions for reaching the app depending on
`.Values.service.type` (`ClusterIP` → `kubectl port-forward` command;
`NodePort` → the node port lookup one-liner; `LoadBalancer` → wait for
external IP) — mirror the pattern from [04-chart-anatomy.md §4.6](../../04-chart-anatomy.md#46-notestxt--post-installupgrade-instructions).

## Validate as you go

**Don't wait until the end to check your work.** After every template you
finish:

```bash
helm lint .
helm template test-release . --debug
```

Fix errors immediately — templating bugs compound fast.

## Install for real

```bash
helm install mychart-demo . --namespace demo --create-namespace
kubectl get all -n demo
helm uninstall mychart-demo -n demo && kubectl delete ns demo
```

Then flip on the Ingress and re-render to confirm the conditional works:

```bash
helm template test-release . --set ingress.enabled=true --set 'ingress.hosts[0].host=demo.local'
```

## Stuck? Compare against the solution

`../solution/mychart/` has a complete, working reference implementation.
**Only look after attempting each task yourself** — the value of this lab is
in writing the templates, not reading them.

## Success criteria

- [ ] `helm lint .` passes with no errors
- [ ] `helm template` renders valid YAML with default values
- [ ] Toggling `ingress.enabled` true/false correctly adds/removes the Ingress resource
- [ ] `helm install` succeeds against your local cluster and pods reach `Running`
- [ ] You used `include` + your helpers everywhere labels/names appear — no copy-pasted label blocks

**Next:** [05-templating-deep-dive.md](../../05-templating-deep-dive.md) (if not already read), then [Lab 5](../lab05-templating/README.md)
