# 8. Hooks & the Release Lifecycle

## 8.1 The problem hooks solve

Some things need to happen **around** a release, not as an ordinary
long-running resource: run a DB migration *before* the new app version
rolls out, back up data *before* an uninstall, run a smoke test *after*
install, clean up a one-off Job once it's done. Hooks let a chart declare
Kubernetes resources (almost always `Job`s) that Helm applies at specific
points in the release lifecycle, outside the normal
render-and-apply-everything-at-once flow.

## 8.2 Declaring a hook

Any template can become a hook via an annotation — no special file
location, no special resource kind requirement (though it's overwhelmingly
`Job` or `Pod` in practice):

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: {{ include "webshop.fullname" . }}-db-migrate
  annotations:
    "helm.sh/hook": pre-upgrade,pre-install
    "helm.sh/hook-weight": "0"
    "helm.sh/hook-delete-policy": before-hook-creation,hook-succeeded
spec:
  template:
    spec:
      restartPolicy: Never
      containers:
        - name: migrate
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
          command: ["./migrate.sh"]
  backoffLimit: 2
```

## 8.3 Hook types

| Hook | Fires |
|---|---|
| `pre-install` | After templates are rendered, before any resources are created |
| `post-install` | After all resources are created and reported healthy |
| `pre-upgrade` | Before an upgrade's resources are applied |
| `post-upgrade` | After an upgrade's resources are applied and healthy |
| `pre-rollback` | Before a rollback applies |
| `post-rollback` | After a rollback applies |
| `pre-delete` | Before resources are deleted on `helm uninstall` |
| `post-delete` | After resources are deleted |
| `test` | Only runs on `helm test <release>` — see [10-testing-linting.md](10-testing-linting.md) |

A resource can list multiple hook types comma-separated (as in §8.2) to fire
on both first install and later upgrades.

## 8.4 Ordering: weights

When several hooks share the same type, `helm.sh/hook-weight` (a string
integer, can be negative) controls execution order — **lowest weight runs
first**. Hooks of equal weight are ordered by resource name (alphabetically)
as a tiebreaker.

```yaml
annotations:
  "helm.sh/hook": pre-upgrade
  "helm.sh/hook-weight": "-5"   # runs before weight "0" hooks
```

Typical pattern: `-10` schema-lock/backup, `0` migration, `10` cache-warm —
each is its own Job resource with its own weight.

Helm waits for each weighted hook to complete (Job reaches `Succeeded`, or
Pod reaches `Ready`/terminates) before moving to the next weight tier, and
before proceeding to the main release resources for a `pre-*` hook.

## 8.5 Cleanup: `hook-delete-policy`

Hook resources are **not** automatically deleted by default — without a
delete policy, every upgrade leaves behind another completed migration Job,
and the *next* upgrade's `kubectl apply` for the same Job name will fail
(`Job` specs are mostly immutable) unless you also set `before-hook-creation`.

```yaml
annotations:
  "helm.sh/hook-delete-policy": before-hook-creation,hook-succeeded
```

| Policy | Deletes the hook resource... |
|---|---|
| `before-hook-creation` (recommended, near-always include this) | Right before a **new** hook of the same name would be created — prevents name collisions on re-runs |
| `hook-succeeded` | Immediately after the hook completes successfully |
| `hook-failed` | Immediately after the hook fails (rarely used alone — you usually want to inspect a failed migration's logs, not have it vanish) |

Common production choice: `before-hook-creation,hook-succeeded` — keeps a
failed hook around for `kubectl logs`/debugging, but cleans up successful
runs so they don't accumulate.

## 8.6 What happens if a hook fails

- A `pre-install`/`pre-upgrade` hook failing **aborts the release** —
  nothing else gets applied. This is exactly the behavior you want for a
  migration: don't roll out new code against a schema the migration
  couldn't update.
- Combine with `--atomic` (see [day1/03-helm-basics.md §3.6](../day1/03-helm-basics.md#36---atomic-and---wait--production-safe-upgrades)) so a
  failed hook triggers an automatic rollback of the whole upgrade attempt,
  not just a halted-and-abandoned state.

## 8.7 Hooks vs. normal resources: important caveats

- **Hooks are not tracked as part of the release's managed resource set**
  the same way normal templates are — `helm uninstall` runs `pre-delete`/
  `post-delete` hooks but hook Job objects with a `hook-succeeded` deletion
  policy will already be gone by then anyway.
- Hooks run with **whatever RBAC permissions the identity running `helm`
  has** — same as everything else Helm applies (no separate hook identity).
- A hook Job's Pod template is subject to normal Kubernetes scheduling —
  it can be delayed by resource pressure, `pending` state, etc. Set
  reasonable `--timeout` on your `helm upgrade` command to avoid an
  indefinitely stuck release.
- `helm template` (pure client-side render, see [day1/04](../day1/04-chart-anatomy.md#48-rendering-locally--your-fastest-feedback-loop)) **does render hook
  resources into its output** unless you pass `--no-hooks`, but obviously
  never *executes* them — it's just showing you what would run.

## 8.8 A complete pre-upgrade migration pattern

```yaml
# templates/hooks/pre-upgrade-migrate-job.yaml
{{- if .Values.migration.enabled }}
apiVersion: batch/v1
kind: Job
metadata:
  name: {{ include "webshop.fullname" . }}-migrate-{{ .Release.Revision }}
  annotations:
    "helm.sh/hook": pre-install,pre-upgrade
    "helm.sh/hook-weight": "0"
    "helm.sh/hook-delete-policy": before-hook-creation,hook-succeeded
spec:
  backoffLimit: 1
  activeDeadlineSeconds: 300
  template:
    spec:
      restartPolicy: Never
      containers:
        - name: migrate
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
          command: ["python", "manage.py", "migrate", "--noinput"]
          envFrom:
            - secretRef:
                name: {{ include "webshop.fullname" . }}-db-credentials
{{- end }}
```

Note the name includes `.Release.Revision` — combined with
`before-hook-creation`, this guarantees a unique, traceable Job name per
attempt while still cleaning up previous ones.

---
**Lab time:** [Lab 8 — DB Migration via pre-upgrade Hook](labs/lab08-hooks/README.md)

**Next:** [09-repositories-oci.md](09-repositories-oci.md)
