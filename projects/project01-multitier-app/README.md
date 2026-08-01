# Project 1 — Multi-Tier Application Chart

**Scenario:** "webshop" is a 3-tier application — a frontend, a backend API,
and a database — currently deployed by hand with `kubectl apply`. You've
been asked to package it as a proper Helm chart so it can be installed
consistently across dev/staging/prod with one command.

**Time:** ~90 min in class, finish as take-home if needed.

## Requirements

Build an **umbrella chart** called `webshop` (see [07-dependencies-subcharts.md](../../day2/07-dependencies-subcharts.md))
composed of three subcharts:

### `frontend` subchart
- Deployment + Service
- Configurable replica count, image, resources
- Readiness **and** liveness probes (HTTP GET on `/`)
- Reads `BACKEND_URL` from an env var pointing at the backend Service

### `backend` subchart
- Deployment + Service
- Configurable replica count, image, resources
- Readiness and liveness probes
- Reads DB connection info from environment variables sourced from a
  **Secret** — never inline a password in `values.yaml` (see
  [13-best-practices-security.md §13.1](../../day2/13-best-practices-security.md#131-secrets-never-in-valuesyaml))

### `database` subchart
- Deployment (StatefulSet is the "more correct" real-world choice for a
  database — a Deployment is acceptable for this project given we're not
  covering StatefulSets, but note in your README which you chose and why)
- A **Secret** holding `POSTGRES_USER`/`POSTGRES_PASSWORD`/`POSTGRES_DB` —
  generate reasonable defaults but make them overridable, and make sure the
  backend subchart's DB env vars reference this same Secret rather than
  duplicating the values
- A PersistentVolumeClaim for data (even if your training cluster's
  StorageClass is minimal/emptyDir-backed — the point is the chart
  correctly *declares* persistence)

### Umbrella chart (`webshop/`)
- `values.yaml` scopes each subchart's config under its own key (see
  [07-dependencies-subcharts.md §7.4](../../day2/07-dependencies-subcharts.md#74-values-scoping-how-the-parent-configures-subcharts))
- An Ingress (in the umbrella chart, not a subchart) routing `/` to
  frontend and `/api` to backend
- A `pre-upgrade,pre-install` hook Job that "runs migrations" (a stub
  command is fine — the point is the hook mechanics, see [08-hooks.md](../../day2/08-hooks.md))
  before backend's new Pods roll out
- A `helm test` smoke test that curls both frontend and backend through
  their Services
- `values-dev.yaml` and `values-prod.yaml` overrides (see [day1/06](../../day1/06-values-and-overrides.md)) —
  dev: 1 replica each, no ingress TLS; prod: multiple replicas, resource
  limits set, ingress TLS configured

## Suggested real, pullable images (no need to build your own)

| Component | Image | Port |
|---|---|---|
| frontend | `nginxdemos/hello:latest` | 80 |
| backend | `kennethreitz/httpbin:latest` | 80 |
| database | `postgres:16-alpine` | 5432 |

## Acceptance criteria / Definition of Done

- [ ] `helm dependency update && helm lint . --with-subcharts` passes clean
- [ ] `helm template` renders successfully with default values, `values-dev.yaml`, and `values-prod.yaml`
- [ ] `helm install` succeeds against your local cluster and all 3 tiers reach `Running`/`Ready`
- [ ] The backend's DB credentials come from a Secret referenced via `secretKeyRef` — `grep -r password templates/` (case-insensitive) turns up no literal values
- [ ] The migration hook Job runs before backend's Pods on a fresh install (check with `kubectl get events --sort-by=.lastTimestamp`)
- [ ] `helm test` passes against a real install
- [ ] Toggling `ingress.enabled` on/off correctly adds/removes the Ingress resource
- [ ] A README in your chart documents every value (or you've run `helm-docs`)

## Reference solution

`solution-notes.md` in this directory explains the design decisions behind
`charts/webshop/` (in this same project directory) — a complete, verified
working implementation. Build your own first; use it to check your
approach, not as a starting point to copy from.
