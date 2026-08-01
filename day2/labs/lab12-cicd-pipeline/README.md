# Lab 12 — A Working CI/CD Pipeline

**Goal:** wire together everything from Day 2 — lint, unit tests, schema
validation, a real cluster install, and a post-deploy smoke test — into one
GitHub Actions pipeline, then trace through exactly what each stage catches
that the others don't.

**Time:** ~30 min (reading + local reproduction) — full push-to-GitHub is a
stretch goal

`charts/webapp/` here is Day 2 Lab 10's chart (already has `helm-unittest`
suites and a `helm test` connection check) — reused so you're reading a
pipeline around a chart you've already tested by hand, not learning two
things at once. `.github/workflows/ci.yml` is a complete, runnable pipeline
built from [12-cicd-gitops.md](../../12-cicd-gitops.md) and [10-testing-linting.md](../../10-testing-linting.md).

## Task 1 — Read the pipeline and map it back to the lectures

Open `.github/workflows/ci.yml`. For each of the 3 jobs, find and write down
which lecture section it implements:

- `lint-and-unittest` — 4 steps, each maps to one testing "layer" from
  [10-testing-linting.md](../../10-testing-linting.md). Which layer does *not* appear in this job, and why
  (hint: what does that layer require that this job intentionally doesn't
  have)?
- `install-and-smoke-test` — note the `needs: lint-and-unittest` — why put
  the cheap checks in a separate, earlier job instead of one big job?
  (Hint: think about GitHub Actions minutes/cost and how fast you want a
  broken lint to fail visibly.)
- `package-and-publish` — note `if: github.ref == 'refs/heads/main'` and
  `needs: install-and-smoke-test` — what two conditions have to both be true
  before a chart ever gets published?

## Task 2 — Reproduce each stage locally

You don't need GitHub to validate this pipeline works — run exactly what
CI would run, from your own machine, against your own cluster:

```bash
cd charts/webapp

# Stage 1 steps
helm lint . --strict
helm plugin install https://github.com/helm-unittest/helm-unittest --verify=false   # skip if already installed
helm unittest .
helm template . | kubeconform -strict -summary            # skip if kubeconform isn't installed
helm template . -f values-ci.yaml | kubeconform -strict -summary

# Stage 2 steps (against your existing local cluster — kind-action just
# automates spinning up an equivalent one inside CI)
helm upgrade --install webapp . --namespace webapp-ci --create-namespace \
  -f values-ci.yaml --wait --timeout 3m --atomic
helm test webapp --namespace webapp-ci
```

Confirm every step passes exactly as it would in CI. Clean up:

```bash
helm uninstall webapp -n webapp-ci
kubectl delete ns webapp-ci
```

## Task 3 — Break each stage on purpose, one at a time

For each break below, predict which job/step will fail **before** running
it, then confirm:

1. Introduce a lint error: add a template referencing
   `{{ .Values.thisKeyDoesNotExist.nested }}` with no `required`/default
   guard, then run `helm lint . --strict` and `helm template .` — which
   fails, and with what kind of error?
2. Break a unit test assumption: temporarily change `replicaCount: 1` to
   `replicaCount: 2` in `values.yaml` without updating
   `tests/deployment_test.yaml`'s "should default to 1 replica" case — run
   `helm unittest .` — confirm it fails with a clear diff, not a cryptic
   error.
3. Revert both changes. Now break the smoke test itself: `helm upgrade
   --install webapp . -n webapp-ci --create-namespace -f values-ci.yaml
   --set replicaCount=0 --wait --atomic` then `helm test webapp -n
   webapp-ci`. Notice the **upgrade itself reports success** — a
   Deployment with 0 desired replicas is trivially "available" from
   Kubernetes' point of view, so `--wait`/`--atomic` see nothing wrong.
   `helm test` is the only stage that actually catches this: it tries to
   reach the app and finds nothing home. This is exactly why a dedicated
   smoke-test stage matters — it validates real behavior that "the
   resources exist and report ready" structurally cannot.

## Stretch goal — actually run it in GitHub Actions

If you have a GitHub repo available (fork this training repo or copy
`charts/webapp` + `.github/workflows/ci.yml` into your own empty repo, with
paths adjusted), push a branch and open a PR to watch `lint-and-unittest`
and `install-and-smoke-test` run for real in Actions — note in particular
how `helm/kind-action` gives the runner a real (if small) Kubernetes
cluster with no infrastructure setup on your part. `package-and-publish`
needs real registry secrets (`REGISTRY_HOST`/`REGISTRY_USER`/
`REGISTRY_PASSWORD`) configured in the repo — skip actually running it
unless you have a registry to publish to, but read through what it does.

## Success criteria

- [ ] You can explain what each of the 3 jobs catches that the others don't
- [ ] All Stage 1 + Stage 2 commands pass locally, reproducing CI exactly
- [ ] You've broken and observed failures at the lint layer, the unittest layer, and the smoke-test layer — three distinct failure modes, three distinct error shapes
- [ ] You can explain why `package-and-publish` is gated on both a branch condition AND a prior job succeeding

**Day 2 core labs complete.** Move on to the capstone work: [projects/](../../../projects/README.md).
