# Lab 8 — Database Migration via a `pre-upgrade` Hook

**Goal:** implement the exact pattern from [08-hooks.md §8.8](../../08-hooks.md#88-a-complete-pre-upgrade-migration-pattern) — a Job that
runs a "migration" before the app rolls out, with correct weighting and
cleanup, and observe the full lifecycle including a deliberate failure.

**Time:** ~30 min

`starter/hookdemo/` has a working Deployment + Service (a simple app) and a
values-gated `migration.enabled` flag already in `values.yaml`. Your job is
to write the hook Job itself.

## Task 1 — Write the hook

Create `starter/hookdemo/templates/migration-job.yaml`:

- `kind: Job`, wrapped in `{{- if .Values.migration.enabled }}`
- Annotations:
  - `helm.sh/hook: pre-install,pre-upgrade`
  - `helm.sh/hook-weight: "0"`
  - `helm.sh/hook-delete-policy: before-hook-creation` **only** (deliberately
    *not* adding `hook-succeeded` here — see the note below)
- Container runs `.Values.migration.command` (a list — use it directly as
  the container's `command`)
- `restartPolicy: Never`, `backoffLimit: 1` on the Job spec (fail fast —
  don't let Kubernetes silently retry a broken migration multiple times)

> **Why not `hook-succeeded` too?** [08-hooks.md §8.5](../../08-hooks.md#85-cleanup-hook-delete-policy) recommends
> `before-hook-creation,hook-succeeded` for production. In this lab we
> deliberately leave `hook-succeeded` off so the completed Job sticks around
> between steps and you can actually inspect it with `kubectl get jobs` /
> `kubectl logs`. With `hook-succeeded` included, a successful migration's
> Job is deleted within moments of completing — good for tidiness in
> production, bad for a training exercise where you want to *see* what
> happened.

## Task 2 — Install and inspect

```bash
cd starter/hookdemo
helm install demo . --namespace hookdemo --create-namespace --wait
kubectl get jobs -n hookdemo
kubectl logs -n hookdemo job/demo-hookdemo-migrate
```

Confirm the Job completed and its logs show your migration command's
output.

## Task 3 — Upgrade and confirm cleanup

```bash
helm upgrade demo . -n hookdemo --set replicaCount=2 --wait
kubectl get jobs -n hookdemo
```

There should be exactly **one** migration Job present, not two — that's
`before-hook-creation` doing its job (pun intended): the old completed Job
gets deleted right before the new one is created.

## Task 4 — make it fail on purpose

```bash
helm upgrade demo . -n hookdemo --set-string 'migration.command[0]=false' --wait --timeout 60s
```

Use `--set-string`, not `--set` — with plain `--set`, the bare word `false`
is parsed as a YAML **boolean**, not the string `"false"`, and you'd get a
confusing schema/type error instead of the migration command actually
running and exiting 1. This is the exact `--set` type-coercion gotcha from
[day1/06 §6.2](../../../day1/06-values-and-overrides.md#62---set-syntax) — a good moment to see it bite for real.
(`false` here is the real Unix command that always exits 1 — a clean way to
force a migration failure without writing broken shell.)

Observe:
- The `helm upgrade` command should **fail** and exit non-zero
- Check `helm status demo -n hookdemo` — the release should show `status:
  failed` for this revision and the Deployment should **not** have picked
  up any change you tried to make in this same command
- `kubectl get jobs -n hookdemo` / `kubectl logs -n hookdemo job/<name>` —
  confirm you can still see why it failed (this is exactly why we chose
  `before-hook-creation` alone for this lab, per the note in Task 1)

## Task 5 — redo Task 4 with automatic rollback

```bash
helm upgrade demo . -n hookdemo --set-string 'migration.command[0]=false' \
  --rollback-on-failure --wait --timeout 60s
# On Helm 3.x, or older Helm 4 installs, use the equivalent (deprecated but
# still functional) flag name instead: --atomic
```

Confirm Helm automatically rolls back this time — `helm history demo -n
hookdemo` should show a new `deployed` revision that is a "Rollback to N"
entry, same mechanism as [day1/03 Lab 2 Part D](../../../day1/labs/lab02-first-release/README.md#part-d--redo-part-c-the-production-safe-way).

## Cleanup

```bash
helm uninstall demo -n hookdemo
kubectl delete ns hookdemo
```

## Success criteria

- [ ] Migration Job runs before the app Deployment's Pods on both fresh install and upgrade
- [ ] Only one migration Job ever exists at a time after multiple upgrades
- [ ] A deliberately-failed migration blocks the release from progressing
- [ ] You've seen automatic rollback (`--rollback-on-failure`/`--atomic`) recover from a failed migration-gated upgrade
- [ ] You can explain why this lab's delete policy omits `hook-succeeded` while production charts often include it

Compare against `../solution/hookdemo/` if stuck.

**Next:** [09-repositories-oci.md](../../09-repositories-oci.md), then [Lab 9](../lab09-oci-registry/README.md)
