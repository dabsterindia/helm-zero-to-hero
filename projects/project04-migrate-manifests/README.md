# Project 4 — Migrate Raw Manifests to a Production-Grade Chart

**Scenario:** `notes-api` has been deployed with `kubectl apply -f` against
hand-maintained YAML for both `dev` and `prod` since the beginning. It
works, but every change means editing two (or more, once staging gets
added) nearly-identical directories by hand, secrets sit in plain text in
Git, and there's no `helm rollback` safety net. Your job: migrate it to a
single, values-driven chart.

**Time:** ~75 min in class, finish as take-home if needed. This is the
most open-ended of the 4 projects — you're authoring a chart from scratch,
same as Day 1 Lab 4, but at real-world scope.

## Start here — read the current state critically

Open `raw-manifests/dev/` and `raw-manifests/prod/` side by side. Before
writing a single line of chart code, list every difference you find
between the two environments' manifests (there are at least 6 — some
obvious, some easy to miss). This list becomes your `values.yaml` schema.

## Requirements

Build a chart at `your-solution/notes-api/` (a starting empty directory is
provided) satisfying:

1. **One chart, driven entirely by values** — no environment-specific
   template logic; only `values-dev.yaml` / `values-prod.yaml` differ.
2. **No secrets in the chart or its values files.** `DB_PASSWORD` must come
   from a Kubernetes Secret referenced via `secretKeyRef` — see
   [13-best-practices-security.md §13.1](../../day2/13-best-practices-security.md#131-secrets-never-in-valuesyaml). Support an `existingSecret` pattern so
   a real deployment can point at a Secret created out-of-band (by a
   secrets operator, or manually) rather than the chart inventing one with
   a default password baked in.
3. **HPA is optional and values-gated**, not hardcoded to exist only in
   prod's manifest directory — `autoscaling.enabled: false` by default,
   `true` with min/max/target-utilization all overridable in
   `values-prod.yaml`.
4. **The ConfigMap's data is fully values-driven** — no hardcoded keys in
   the template; consumers should be able to add a new config key via
   `values.yaml` alone, without a template change.
5. **Resource requests/limits, replica count, and image tag** all come from
   values, with sane, safe defaults in `values.yaml` itself (see
   [day1/06 §6.3](../../day1/06-values-and-overrides.md#63-designing-a-good-valuesyaml)).
6. **`Chart.yaml` version starts at `1.0.0`** — this is a first release of
   a *chart* even though the app itself has been running for a while.
7. **`helm lint --strict` and `helm template` (against both env values
   files) both pass clean.**
8. **A `helm-unittest` suite** (see [10-testing-linting.md §10.4](../../day2/10-testing-linting.md#104-layer-4--helm-unittest-the-helm-unittest-plugin)) covering
   at minimum: HPA absent by default, HPA present + correctly configured
   when enabled; ConfigMap contains exactly the keys from values.

## A note on what NOT to preserve

The raw manifests hardcode `namespace: notes-dev` / `namespace: notes-prod`
directly in every resource's `metadata`. **Don't carry this into the
chart** — namespace should be supplied at install time
(`--namespace`/`-n`), never baked into templates; see why in
[13-best-practices-security.md §13.7](../../day2/13-best-practices-security.md#137-avoid-cluster-scoped-resources-in-application-charts) (a namespace-scoped resource
hardcoding its own namespace is a milder version of the same "shouldn't be
the chart's decision" problem cluster-scoped resources have).

## Acceptance criteria / Definition of Done

- [ ] `helm lint . --strict` passes (note: `helm lint` only *warns* on a missing `required` value, it doesn't hard-fail even with `--strict` — `helm template`/`helm install` are what actually enforce it, see below)
- [ ] `helm template . -f values-dev.yaml --set database.password=anything` and the same with `values-prod.yaml` both render successfully and correctly reproduce every difference you catalogued in the "start here" step (the `--set` is required and deliberate: `values-dev.yaml`/`values-prod.yaml` are committed to git and must never contain a real password — see Requirement 2)
- [ ] `grep -ri password templates/ values*.yaml` finds zero literal secret values
- [ ] `helm unittest .` passes, covering the HPA on/off cases at minimum
- [ ] A real `helm install` against your cluster reaches `Running`, and `kubectl get hpa` shows nothing when installed with dev values, and shows the HPA when installed with prod values
- [ ] Chart version is `1.0.0`; a follow-up PR notes in a comment/README what the *next* version bump would be for a hypothetical future change (practice from [11-packaging-publishing.md §11.1](../../day2/11-packaging-publishing.md#111-semantic-versioning-discipline-for-chartyaml-version))

## Reference solution

`solution-chart/notes-api/` is a complete, verified working
implementation, with `solution-notes.md` explaining the design choices.
Attempt your own chart in `your-solution/` first.
