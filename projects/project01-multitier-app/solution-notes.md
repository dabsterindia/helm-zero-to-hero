# Project 1 — Solution Notes

Read this after attempting the project yourself. It explains the *why*
behind `charts/webshop/`'s design, not just the *what* — the code itself is
the answer key; this is the reasoning.

## Structure

```
charts/webshop/                  # umbrella chart
├── Chart.yaml                    # 3 local dependencies: frontend, backend, database
├── values.yaml / values-dev.yaml / values-prod.yaml
├── templates/
│   ├── ingress.yaml               # only resource that spans tiers — lives at umbrella level
│   ├── migration-job.yaml          # pre-install,pre-upgrade hook
│   └── tests/test-connection.yaml   # helm test: checks BOTH frontend and backend
└── charts/
    ├── frontend/   (Deployment + Service)
    ├── backend/    (Deployment + Service, DB-aware)
    └── database/   (Deployment + Service + Secret + PVC)
```

## Key decisions

**Why is Ingress in the umbrella chart, not a subchart?** It routes across
*multiple* tiers (`/` → frontend, `/api` → backend) — it doesn't belong to
either one individually. General rule: a resource lives in the subchart
that owns it exclusively; anything that spans subcharts belongs in the
umbrella.

**How does `backend` find `database` without the umbrella wiring them
together explicitly?** They're sibling subcharts under the same release, so
both see the same `.Release.Name` at render time. `backend`'s template
computes the database's Service name and Secret name using the *same*
naming convention `database`'s own templates use
(`{{ .Release.Name }}-database`, `{{ .Release.Name }}-db-credentials`) —
see `charts/backend/templates/deployment.yaml`. This is a deliberate,
accepted coupling (Bitnami's own umbrella charts do exactly this for their
bundled Postgres/Redis subcharts) — not a hack. The escape hatch is
`backend.database.host` / `backend.database.existingSecretName`: set either
explicitly to point at a database that isn't the bundled subchart at all
(e.g. a managed RDS instance in prod), matching the `existingSecret`
pattern from [13-best-practices-security.md §13.1](../../day2/13-best-practices-security.md#131-secrets-never-in-valuesyaml).

**Why can the umbrella's `ingress.yaml` read
`.Values.backend.service.port`?** Helm coalesces every subchart's values
into the *parent's* rendering context too, nested under the subchart's
name — this was verified directly while building this solution (`helm
template ... -s templates/ingress.yaml` renders port `80` with zero
explicit override in `values.yaml`, pulled straight from
`charts/backend/values.yaml`'s own default). This is what makes the
umbrella's cross-cutting templates (Ingress here) able to read subchart
config without the umbrella needing to duplicate every subchart default.

**Why a Deployment for `database`, not a StatefulSet?** Called out
explicitly in a template comment in `charts/database/templates/deployment.yaml`.
StatefulSets (stable pod identity + stable per-replica storage) are the
textbook-correct choice for a real database, but this course doesn't cover
them, and a single-replica Deployment with `strategy.type: Recreate` (never
run two Postgres processes against the same PVC) behaves identically for a
1-replica case. Calling out a deliberate simplification like this in your
own chart's docs — rather than silently shipping it — is itself good
practice.

**Why `database.enabled` as a `condition` instead of just deleting the
subchart in prod?** So the *same chart* handles both "give me a
self-contained, fully bundled stack for dev/demo" and "use my existing
managed database in prod" — toggle one value, don't fork the chart. See
[07-dependencies-subcharts.md §7.6](../../day2/07-dependencies-subcharts.md#76-condition-and-tags--turning-dependencies-onoff).

## Verified locally

This solution was installed end-to-end against a real cluster during
authoring: `helm dependency update && helm lint . --with-subcharts` clean,
`helm template` clean against default/dev/prod values, `helm install`
brought up all 3 tiers to `Running`, the migration Job completed *before*
backend's Pods (confirmed via `kubectl get events --sort-by=.lastTimestamp`),
`kubectl exec` into the backend Pod confirmed `DATABASE_PASSWORD` etc. were
populated correctly from the Secret (not hardcoded), and `helm test` passed
against both frontend and backend.

## Where a real team would go further

- StatefulSet + `volumeClaimTemplates` for the database instead of a
  Deployment + standalone PVC
- `NetworkPolicy` restricting backend→database traffic only, frontend→backend
  only (see [13-best-practices-security.md §13.6](../../day2/13-best-practices-security.md#136-networkpolicy--dont-assume-flat-cluster-networking))
- `podSecurityContext`/`securityContext` hardening on all 3 Deployments
  (see [13-best-practices-security.md §13.4](../../day2/13-best-practices-security.md#134-pod-security))
- A real migration tool invocation in `migration-job.yaml` instead of the
  `echo` stub
- `values.schema.json` validating the umbrella's values (see [day1/06 §6.6](../../day1/06-values-and-overrides.md#66-validating-values-valuesschemajson))
