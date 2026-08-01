# Lab 6 — Multi-Environment Values

**Goal:** apply the layered-values pattern from [06-values-and-overrides.md](../../06-values-and-overrides.md) to
drive `dev` / `staging` / `prod` deployments of the same chart, and practice
reasoning about values precedence.

**Time:** ~30 min

The chart in `starter/webapp/` is complete and working (templating is not
the focus of this lab) — your job is to write three **small, delta-only**
values override files.

## Task 1 — `values-dev.yaml`

Requirements for the dev environment:
- 1 replica
- image tag `latest`
- Ingress disabled (dev is accessed via port-forward)
- Low resource requests/limits (dev nodes are small)
- `env.LOG_LEVEL` = `debug`

## Task 2 — `values-staging.yaml`

- 2 replicas
- image tag `staging` (a floating tag staging always tracks)
- Ingress enabled, host `app.staging.example.com`
- Moderate resources
- `env.LOG_LEVEL` = `info`

## Task 3 — `values-prod.yaml`

- 5 replicas
- image tag pinned to a real semver, e.g. `1.4.2` (never `latest` in prod —
  explain why in your own words as a comment in the file)
- Ingress enabled, host `app.example.com`, with TLS section populated
  (`ingress.tls`)
- Generous resources
- `env.LOG_LEVEL` = `warn`

Keep each file to **only the keys that differ from `values.yaml`**. If you
find yourself repeating most of `values.yaml`'s content, stop and reconsider
— re-read [06-values-and-overrides.md §6.4](../../06-values-and-overrides.md#64-multi-environment-strategy-layered-values-files).

## Task 4 — render and diff all three

```bash
cd starter/webapp
helm template app . -f values.yaml -f values-dev.yaml     > /tmp/dev.yaml
helm template app . -f values.yaml -f values-staging.yaml > /tmp/staging.yaml
helm template app . -f values.yaml -f values-prod.yaml    > /tmp/prod.yaml

diff /tmp/dev.yaml /tmp/staging.yaml
diff /tmp/staging.yaml /tmp/prod.yaml
```

Confirm the diffs contain exactly the deltas you intended — nothing more,
nothing less.

## Task 5 — precedence puzzle

Without changing any files, predict the output of each command below, THEN
run it and check yourself:

```bash
# (a) which replicaCount wins?
helm template app . -f values-prod.yaml --set replicaCount=1 | grep -A1 "kind: Deployment" 

# (b) which log level wins? (file order matters!)
helm template app . -f values-prod.yaml -f values-dev.yaml | grep LOG_LEVEL

# (c) same files, reversed order — does the answer change?
helm template app . -f values-dev.yaml -f values-prod.yaml | grep LOG_LEVEL
```

Write one sentence per command explaining *why* Helm resolved it that way,
citing the precedence order from [06-values-and-overrides.md §6.1](../../06-values-and-overrides.md#61-where-values-can-come-from).

## Bonus — schema validation

Add a `values.schema.json` (see [06-values-and-overrides.md §6.6](../../06-values-and-overrides.md#66-validating-values-valuesschemajson)) that:
- requires `image.repository`
- restricts `env.LOG_LEVEL` to the enum `debug`, `info`, `warn`, `error`

Then confirm this fails with a clear schema error:
```bash
helm template app . -f values.yaml --set env.LOG_LEVEL=verbose
```

## Success criteria

- [ ] Three override files exist, each under ~15 lines, containing only deltas
- [ ] `helm template` succeeds for all three environments
- [ ] You can correctly predict `-set` vs `-f` precedence and file-order precedence without running the command first
- [ ] (Bonus) invalid `LOG_LEVEL` is rejected before rendering, with a readable error

Compare against `../solution/webapp/` if stuck.

**Day 1 complete!** Continue to [Day 2 Agenda](../../../day2/00-agenda.md).
