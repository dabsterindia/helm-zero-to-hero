# Lab 10 — Write Chart Tests

**Goal:** apply all 5 testing layers from [10-testing-linting.md](../../10-testing-linting.md) to one chart:
`helm lint`, `helm template` + `kubeconform`, `helm unittest`, and a real
`helm test` runtime smoke test.

**Time:** ~30 min

`starter/webapp/` is a chart with a Deployment, Service, and Ingress
(similar shape to Day 1's charts — nothing new to learn there). Your job is
entirely in the testing layer.

## Setup

```bash
helm plugin install https://github.com/helm-unittest/helm-unittest --verify=false
# --verify=false is required on Helm 4, which verifies plugin sources by
# default; helm-unittest doesn't yet publish the provenance files Helm 4
# checks for. Skipping verification is fine for a plugin this widely used,
# but always inspect a new plugin's source before doing this in a real org.
```

(Optional, for the `kubeconform` step) install kubeconform per
https://github.com/yannh/kubeconform#installation.

## Task 1 — `helm lint`

```bash
cd starter/webapp
helm lint . --strict
```

Fix any warnings until this is clean.

## Task 2 — Unit tests with `helm-unittest`

Write `starter/webapp/tests/deployment_test.yaml` covering these 4 cases
(see [10-testing-linting.md §10.4](../../10-testing-linting.md#104-layer-4--helm-unittest-the-helm-unittest-plugin) for the exact YAML shape):

1. Default values → `spec.replicas` equals `1`
2. `replicaCount: 4` set → `spec.replicas` equals `4`
3. Default values → the container's `image` field equals
   `"nginxdemos/hello:1.0.0"` (i.e. falls back to `.Chart.AppVersion`)
4. `image.tag: "2.5.0"` set → the container's `image` field equals
   `"nginxdemos/hello:2.5.0"`

Then add `starter/webapp/tests/ingress_test.yaml` covering:

5. Default values (`ingress.enabled: false`) → **zero** documents render
   from `templates/ingress.yaml` (use `hasDocuments: {count: 0}`)
6. `ingress.enabled: true` → **one** document renders

Run them:

```bash
helm unittest .
```

All 6 assertions must pass.

## Task 3 — Render + schema validation (skip if you didn't install kubeconform)

```bash
helm template demo . | kubeconform -strict -summary
```

## Task 4 — A real `helm test` smoke test

Write `starter/webapp/templates/tests/test-connection.yaml` — a `test`-hook
Pod that `wget`s the Service and fails if it doesn't get a response (see
[10-testing-linting.md §10.5](../../10-testing-linting.md#105-layer-5--helm-test-post-install-smoke-tests-in-cluster)). Then run it for real against your cluster:

```bash
helm install demo . --namespace testing-lab --create-namespace --set image.tag=latest --wait
helm test demo -n testing-lab
kubectl logs -n testing-lab demo-webapp-test-connection    # (name depends on what you called it)
```

(`--set image.tag=latest`: `values.yaml` leaves `image.tag` empty on
purpose so the fallback-to-`.Chart.AppVersion` logic Task 2's unit tests
check actually runs — but `nginxdemos/hello:1.0.0` isn't a real published
tag, only `latest` and a few numbered ones are. This is exactly the
distinction between the testing layers: `helm unittest` validates template
*logic* without ever touching a registry; only a real install validates
that the resulting image reference actually resolves to something
pullable.)

Confirm it reports success. Then break it on purpose — scale to zero
replicas so there's genuinely nothing to answer the request:

```bash
helm upgrade demo . -n testing-lab --set image.tag=latest --set replicaCount=0 --wait
helm test demo -n testing-lab   # should now report Phase: Failed, non-zero exit
```

## Cleanup

```bash
helm uninstall demo -n testing-lab
kubectl delete ns testing-lab
```

## Success criteria

- [ ] `helm lint . --strict` passes
- [ ] All 6 `helm unittest` assertions pass
- [ ] (If installed) `kubeconform` reports no schema errors
- [ ] `helm test` passes against a real install, and you've confirmed it correctly fails when you break it

Compare against `../solution/webapp/` if stuck.

**Next:** [11-packaging-publishing.md](../../11-packaging-publishing.md), then [Lab 11](../lab11-packaging-publishing/README.md)
