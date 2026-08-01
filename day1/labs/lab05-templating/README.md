# Lab 5 — Templating Exercises

**Goal:** drill the templating constructs from [05-templating-deep-dive.md](../../05-templating-deep-dive.md) in
isolation — pipelines, whitespace control, `range`/`with` scoping, the `$`
root-context trap, named templates, and `toYaml`/`required`/`fail`.

**Time:** ~60 min

This lab uses a single chart, `starter/webapp/`, with 6 independent
exercises spread across its templates. Each is marked `# EXERCISE N`. Work
through them in order — later exercises build on constructs from earlier
ones.

Validate constantly:

```bash
cd day1/labs/lab05-templating/starter/webapp
helm lint .
helm template demo . --debug
```

## Exercise 1 — Pipelines & whitespace (`templates/deployment.yaml`)

The container name must be `.Release.Name`, lowercased, with any trailing
`-` trimmed, capped at 63 characters. Write it as a **single pipeline**
(don't use an intermediate `{{- $var := ... }}`).

## Exercise 2 — `range` over a map (`templates/deployment.yaml`, env block)

`.Values.env` is a map of `KEY: value` pairs. Render each as a Kubernetes
`env:` entry (`name` / `value`). Values must be quoted (use `quote`) since
some are numeric-looking strings that must stay strings.

## Exercise 3 — The `$` root-context trap (`templates/deployment.yaml`, sidecars block)

`.Values.sidecars` is a list of `{name, image}` objects. Render each as an
extra container. **Each sidecar's image must be prefixed with the same
global registry as the main container**, i.e. `{{ .Values.image.registry
}}/...`. Since you're inside a `range`, `.Values` isn't reachable as `.` —
you need `$`. Get this wrong on purpose first, run `helm template`, see the
error, then fix it — that's the point of the exercise.

## Exercise 4 — `with` scoping (`templates/deployment.yaml`, resources block)

Only emit a `resources:` block at all if `.Values.resources` is non-empty,
using `with` (not `if`). Inside the `with` block, pipe the scoped value
through `toYaml`.

## Exercise 5 — Named templates (`templates/_helpers.tpl` + `templates/configmap.yaml`)

Write a named template `webapp.imageRef` that takes the whole root context
and returns `"<registry>/<repository>:<tag-or-appVersion>"` as a single
string (pull the pieces from `.Values.image.*` and `.Chart.AppVersion`).
Call it via `include` from **both** `deployment.yaml`'s main container image
field **and** `configmap.yaml` (which records the deployed image in a
`deployed-image` key, for later `kubectl describe` debugging). This is the
whole point of named templates: define logic once, call it from multiple
places, never let the two copies drift.

## Exercise 6 — `required` / `fail` guard rails (`templates/secret.yaml`)

`values.yaml` has an intentionally **missing** `database.passwordSecretRef`
key. Use `required` so that rendering this chart with the default values
fails with a clear, human-readable error message instead of producing a
Secret with an empty/nil field. Then fix `values.yaml` to supply it and
confirm the render succeeds.

## Running the whole thing

```bash
helm template demo . --debug
```

Should render cleanly with **zero** errors once all 6 exercises are done
(after you've supplied the missing value for Exercise 6).

## Success criteria

- [ ] All 6 exercises render correctly via `helm template`
- [ ] `helm lint .` passes
- [ ] You intentionally broke Exercise 3 once to see the `$` error, then fixed it
- [ ] You can explain, without looking it up, when to use `include` vs the raw `template` keyword (hint: piping)

Compare against `../solution/webapp/` once you're done (or stuck for more
than ~10 min on any single exercise).

**Next:** [06-values-and-overrides.md](../../06-values-and-overrides.md), then [Lab 6](../lab06-values-overrides/README.md)
