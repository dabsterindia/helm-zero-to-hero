# Lab 7 — Build an Umbrella Chart

**Goal:** compose a small multi-service application (`frontend` + `backend`
+ optional `cache`) as independent local subcharts under one umbrella
chart, sharing config via `global` values and toggling components with
`condition`.

**Time:** ~45 min

This lab is fully offline — no external chart repository needed — so you
can focus entirely on composition mechanics. (A stretch goal at the bottom
swaps in a real Bitnami dependency, which does need network access.)

## What's already built for you

`starter/webshop/charts/frontend/` and `charts/backend/` are **complete,
working charts** — simple Deployment + Service, nothing new. Don't modify
them; the lab is about the umbrella layer, not re-teaching Day 1 templating.
`charts/cache/` is also complete.

## Task 1 — Wire up `Chart.yaml` dependencies

Edit `starter/webshop/Chart.yaml`. Declare all three as local file
dependencies (no repository fetch needed for local subcharts — see
[07-dependencies-subcharts.md §7.3](../../07-dependencies-subcharts.md#73-local-subcharts-no-external-repo-needed)):

- `frontend` and `backend` are always installed (no condition)
- `cache` should only install when `.Values.cache.enabled` is `true` — add a
  `condition` for it

## Task 2 — Scope values correctly

Edit `starter/webshop/values.yaml`. Each subchart's config must live under
a key matching its name (`frontend:`, `backend:`, `cache:`) — see
[07-dependencies-subcharts.md §7.4](../../07-dependencies-subcharts.md#74-values-scoping-how-the-parent-configures-subcharts). Set:

- `frontend.replicaCount: 2`, `frontend.image.tag: "1.0.0"`
- `backend.replicaCount: 2`, `backend.image.tag: "1.0.0"`
- `cache.enabled: false` (off by default — this app works without a cache,
  it's just faster with one)

## Task 3 — Add a `global` block

Both `frontend` and `backend` subcharts already read
`.Values.global.imageRegistry` in their templates (check their
`deployment.yaml` — that part's done for you). Add a `global:` block to the
umbrella's `values.yaml` setting `imageRegistry: registry.example.com`, and
confirm (by rendering) that **both** subcharts pick it up without you
setting it in each subchart's own namespaced values.

## Validate

```bash
cd starter/webshop
helm dependency update .    # picks up the local chart dirs under charts/
helm lint . --with-subcharts
helm template shop . --debug
```

Confirm in the output:
- Both `frontend` and `backend` Deployments exist, with image references
  prefixed by `registry.example.com/`
- **No** `cache` resources are rendered (it's disabled)

Now flip it on and confirm the opposite:

```bash
helm template shop . --set cache.enabled=true | grep -A3 "kind: Deployment"
```

You should now see 3 Deployments.

## Task 4 — Override a deeply-nested subchart value from the CLI

Without editing any files, bump only the backend's replica count to 5 at
render time:

```bash
helm template shop . --set backend.replicaCount=5 | grep -B5 "app: backend" | grep replicas
```

## Stretch goal (needs network) — swap in a real dependency

Replace the local `cache` subchart with the real Bitnami `redis` chart:

```yaml
# Chart.yaml
dependencies:
  - name: redis
    version: "18.x.x"
    repository: "https://charts.bitnami.com/bitnami"
    condition: redis.enabled
```

```bash
helm dependency update .
```

Note this now downloads a real `.tgz` into `charts/` and writes/updates
`Chart.lock` — inspect both files afterward and relate them back to
[07-dependencies-subcharts.md §7.2](../../07-dependencies-subcharts.md#72-declaring-dependencies).

## Success criteria

- [ ] `helm dependency update` completes with no errors
- [ ] `helm lint . --with-subcharts` passes
- [ ] Default render includes frontend + backend, excludes cache
- [ ] `--set cache.enabled=true` adds the cache Deployment
- [ ] `global.imageRegistry` is visible in both subcharts' rendered image references without being set per-subchart

Compare against `../solution/webshop/` if stuck.

**Next:** [08-hooks.md](../../08-hooks.md), then [Lab 8](../lab08-hooks/README.md)
