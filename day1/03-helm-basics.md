# 3. Helm Basics — Installing, Upgrading, Rolling Back

## 3.1 Installing a release

```bash
helm install my-nginx bitnami/nginx
```

Anatomy of that command: `helm install <release-name> <chart-reference>`.
`bitnami/nginx` means "the `nginx` chart from the `bitnami` repo you added
earlier." You can also install from a local directory, a packaged `.tgz`, or
a URL:

```bash
helm install my-app ./my-chart              # local chart directory
helm install my-app ./my-chart-1.2.0.tgz    # packaged chart
helm install my-app oci://registry.example.com/charts/my-app --version 1.2.0  # OCI
```

Useful flags you'll use constantly:

```bash
helm install my-nginx bitnami/nginx \
  --namespace web --create-namespace \   # target namespace, create if missing
  --set replicaCount=2 \                 # override a single value
  -f my-values.yaml \                    # override with a values file
  --version 15.3.2 \                     # pin a specific chart version
  --dry-run=client --debug               # render + validate WITHOUT installing (Helm 3: bare --dry-run also works; Helm 4 wants "client" or "server" explicitly)
```

`--dry-run=client --debug` is your best friend — it renders the final manifests
and runs them through the API server's admission/validation as a dry run,
without actually creating anything. Use it before every real install/upgrade
until it's muscle memory.

## 3.2 Inspecting a release

```bash
helm list                       # releases in current namespace
helm list --all-namespaces      # everywhere
helm status my-nginx            # current state + NOTES.txt output again
helm get values my-nginx        # the values actually used for this release
helm get manifest my-nginx      # the exact YAML that got applied
helm get all my-nginx           # values + manifest + hooks + notes, everything
```

`helm get manifest` is the ground truth for "what is actually running" — more
reliable than re-reading the chart source, because it reflects the *rendered*
result, post-templating.

## 3.3 Upgrading a release

Change something — a value, the chart version, anything — and:

```bash
helm upgrade my-nginx bitnami/nginx --set replicaCount=3
```

This creates a **new revision**. Nothing is destroyed; Helm computes what
changed since the last revision and applies a 3-way merge patch (comparing
old manifest, live cluster state, and new manifest) to the cluster — same
mechanism as `kubectl apply`.

Handy pattern — `upgrade` if the release exists, `install` if it doesn't:

```bash
helm upgrade --install my-nginx bitnami/nginx -f values.yaml
```

You'll use `upgrade --install` in almost every CI/CD pipeline (see
[day2/12-cicd-gitops.md](../day2/12-cicd-gitops.md)) because it's idempotent — safe to run whether
or not the release already exists.

## 3.4 Release history and rollback

```bash
helm history my-nginx
```

```
REVISION  UPDATED                   STATUS      CHART         APP VERSION  DESCRIPTION
1         Mon Jan 12 10:02:11 2026  superseded  nginx-15.3.2  1.25.3       Install complete
2         Mon Jan 12 10:15:44 2026  deployed    nginx-15.4.0  1.25.4       Upgrade complete
```

Something broke in revision 2? Roll back:

```bash
helm rollback my-nginx 1          # back to revision 1
helm rollback my-nginx            # back to the immediately previous revision
```

Rollback is itself recorded as a **new revision** (so history is 1, 2, 3 —
revision 3 rolls the *content* back to revision 1, but the counter keeps
climbing). This is important: you can never lose history by rolling back.

## 3.5 Uninstalling

```bash
helm uninstall my-nginx
```

By default this deletes all resources **and** the release history. Keep
history for post-mortem/audit purposes with:

```bash
helm uninstall my-nginx --keep-history
helm status my-nginx   # still queryable afterwards
```

## 3.6 `--atomic` / `--rollback-on-failure` and `--wait` — production-safe upgrades

Two flags you should treat as close to mandatory in real pipelines:

```bash
helm upgrade --install my-app ./chart \
  --wait --timeout 5m \        # block until resources report Ready, or time out
  --atomic                     # on failure, automatically roll back to the last good revision
  # Helm 4: --rollback-on-failure is the current name for the same behavior;
  # --atomic still works as a backward-compatible (deprecated) alias.
```

- `--wait` makes Helm poll until Deployments/StatefulSets/Jobs report ready
  (or the timeout hits) instead of returning the instant `kubectl apply`
  finishes — critical for CI/CD, where "the command exited 0" needs to mean
  "the app is actually healthy."
- `--atomic`/`--rollback-on-failure` implies `--wait` and automatically runs
  a rollback for you if the upgrade fails partway. Without it, a failed
  upgrade can leave your release in a broken, half-applied state that
  requires a manual rollback.

## 3.7 Command reference used so far

```bash
helm repo add / update / list
helm search repo / hub
helm install / upgrade / uninstall
helm list / status / history / rollback
helm get values / manifest / notes / all
helm template          # render only, no API calls (see next section)
```

---
**Lab time:** [Lab 2 — Your First Release: install, upgrade, rollback, uninstall](labs/lab02-first-release/README.md)

**Next:** [04-chart-anatomy.md](04-chart-anatomy.md)
