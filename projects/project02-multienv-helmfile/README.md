# Project 2 — Multi-Environment Deployment with Helmfile

**Scenario:** you're managing `webshop` (Project 1's chart) across
dev/staging/prod. `helm upgrade --install ... -f values-X.yaml` by hand
works, but as the number of releases grows (this app today, three more
next quarter), remembering the right flags per environment/release doesn't
scale. **Helmfile** lets you declare "these releases, in these
environments, with these values" as data, and drive the whole fleet with
one command.

**Time:** ~45 min. This project is pre-built and fully working (unlike
Projects 1/3/4) — the learning here is in *reading, running, and extending*
a Helmfile setup, not authoring one from a blank file.

## What's already here

```
helmfile.yaml                        # the release/environment declarations
environments/
├── dev/values.yaml                   # matches Project 1's values-dev.yaml
├── staging/values.yaml                # NEW — staging didn't exist as a values file in Project 1
└── prod/values.yaml                   # matches Project 1's values-prod.yaml
```

`helmfile.yaml` declares one release, `webshop-{{ .Environment.Name }}`,
templated so the exact same release definition produces `webshop-dev`,
`webshop-staging`, or `webshop-prod` depending on which environment you
select with `-e`.

## Install Helmfile

```bash
brew install helmfile          # macOS
# or see https://github.com/helmfile/helmfile#installation
helmfile --version
```

## Task 1 — Read `helmfile.yaml`

Open it. Identify:
- Where environments are declared, and how `{{ .Environment.Name }}` gets
  substituted into both the release `name` and `namespace`
- How the chart path (`../project01-multitier-app/charts/webshop`) is
  resolved — relative to what?
- Which values file gets loaded for a given `-e <env>` invocation, and how
  that maps to the per-environment layering pattern from
  [day1/06-values-and-overrides.md](../../day1/06-values-and-overrides.md)

## Task 2 — Render each environment and diff them

```bash
helmfile -e dev template     > /tmp/dev.yaml
helmfile -e staging template > /tmp/staging.yaml
helmfile -e prod template    > /tmp/prod.yaml

diff /tmp/dev.yaml /tmp/staging.yaml
diff /tmp/staging.yaml /tmp/prod.yaml
```

Confirm: dev has no Ingress resource at all; staging and prod do, with
different hosts; replica counts differ per environment.

## Task 3 — Sync (install) an environment for real

```bash
helmfile -e dev sync
kubectl get all -n webshop-dev
helmfile -e dev test        # runs `helm test` for every release in this environment
```

## Task 4 — Add a `staging` values delta that doesn't exist yet

`environments/staging/values.yaml` currently doesn't set any resource
limits (it inherits the chart's own small defaults). Add `resources`
overrides for `frontend` and `backend` under staging that sit *between*
dev's implicit defaults and prod's generous limits — then re-render and
confirm your change took effect:

```bash
helmfile -e staging template | grep -A4 "resources:"
```

## Task 5 — Destroy

```bash
helmfile -e dev destroy
kubectl delete ns webshop-dev
```

## Discussion

1. What would you add to `helmfile.yaml` to manage a *second* application
   (say, an internal admin dashboard) across the same 3 environments,
   without duplicating the `environments:` block?
2. Helmfile has a `diff` subcommand (via the `helm-diff` plugin) that shows
   what a `sync` *would* change before you run it — how does this compare
   to `helm upgrade --dry-run` from [day1/03](../../day1/03-helm-basics.md#31-installing-a-release), and when would you reach
   for one over the other?
3. This project's `helmfile.yaml` has no `repositories:` block — why not,
   given [09-repositories-oci.md](../../day2/09-repositories-oci.md) covers `helm repo add`? (Hint: what kind
   of chart reference is `../project01-multitier-app/charts/webshop`?)

## Definition of Done

- [ ] You can explain every line of the existing `helmfile.yaml` without looking anything up
- [ ] `helmfile -e <env> template` succeeds for all 3 environments
- [ ] Task 4's staging resource overrides render correctly and sit between dev and prod
- [ ] You've run a real `helmfile sync` + `helmfile test` + `helmfile destroy` cycle against your cluster
- [ ] You have written answers (even short ones) to all 3 discussion questions
