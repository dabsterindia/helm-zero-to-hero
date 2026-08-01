# Project 4 — Solution Notes

Read after attempting the project yourself.

## The 6+ differences between `raw-manifests/dev/` and `raw-manifests/prod/`

If your catalogue from the "start here" step didn't find all of these,
that's exactly the kind of drift that makes hand-maintained duplicate
manifests dangerous — it's easy to miss one during a review:

1. `replicas`: 1 vs 4
2. `image` tag: `latest` vs `0.4` (dev floats, prod is pinned — see
   [day1/06 §6.4](../../../day1/06-values-and-overrides.md#64-multi-environment-strategy-layered-values-files) on why that's backwards from best practice, and note the
   solution chart still defaults to `latest` in `values.yaml` — only
   `values-prod.yaml` pins it, matching real practice)
3. `LOG_LEVEL` env var: `debug` vs `warn`
4. `DB_PASSWORD`: **hardcoded literal values in both**, and *different*
   literal values — meaning changing the prod DB password required editing
   YAML checked into git
5. `resources` requests/limits: notably smaller in dev
6. `HorizontalPodAutoscaler`: **exists only in prod's directory**, not
   toggled by config — a whole extra file to remember to keep in sync
7. (Easy to miss) `ConfigMap` data: `FEATURE_FLAG_NEW_EDITOR` and
   `MAX_NOTE_LENGTH` have *different values*, not just different files
8. (Easy to miss) `namespace` is hardcoded per-resource
   (`notes-dev`/`notes-prod`) directly in the YAML — see why the chart
   deliberately does NOT carry this forward, in the main README's "A note
   on what NOT to preserve" section

## Design decisions

**The `required` password guard, not a fallback default.** Look at
`templates/secret.yaml` and `values.yaml`'s `database.password: ""` — there
is deliberately no plausible-looking default. A default like
`"changeme"` gets forgotten and shipped to prod far more often than an
empty string that hard-fails the render. This was verified directly: `helm
template .` with no override fails immediately with a readable error;
`helm lint` only *warns* (even with `--strict`) rather than hard-failing —
worth knowing, since it means lint alone isn't sufficient CI coverage for
this guard. `helm template`/`helm install` are what actually enforce it.

**The `ternary` bug this solution hit (and fixed) during authoring.**
An earlier draft of `templates/deployment.yaml` had:
```
{{- $secretKey := .Values.database.existingSecret | ternary .Values.database.existingSecretPasswordKey "password" -}}
```
This fails with `wrong type for value; expected bool; got string` —
piping a value into `ternary` puts it in the **last** argument slot (the
condition), and `ternary`'s condition must be a real boolean, not a
truthy/falsy string. The fix:
```
{{- $secretKey := ternary .Values.database.existingSecretPasswordKey "password" (ne .Values.database.existingSecret "") -}}
```
wrapping the check in `ne ... ""` to produce an actual bool. Worth knowing
this exact failure mode — it's one of the more common `ternary` mistakes.

**ConfigMap keys are `range`-quoted, not `toYaml`'d directly.** Kubernetes'
API requires every `ConfigMap.data` value to be a string. `toYaml` on a map
containing a bare (unquoted) number would emit an unquoted YAML scalar,
which the API server rejects. `{{- range $k, $v := .Values.config }}{{ $k
}}: {{ $v | quote }}{{- end }}` forces every value through `quote`
regardless of what type a user wrote in their values file.

**An alternative to the `required`-password pattern worth knowing:** a
chart can instead auto-generate a random password using Helm's `lookup`
function to check for (and reuse) a previously-generated Secret across
upgrades, only generating a fresh `randAlphaNum` value on first install.
This solution didn't use that approach — it adds real complexity (`lookup`
returns empty results under `helm template`/most `helm-unittest` runs,
since there's no live cluster to query, which would need to be
special-cased in tests) for a benefit (zero required manual input) that
doesn't clearly outweigh the simplicity of "the installer explicitly
supplies a password." Both are legitimate; know the trade-off.

## Verified locally

`helm lint . --strict` clean; `helm template` against both
`values-dev.yaml` and `values-prod.yaml` (with `--set
database.password=...`) renders correctly and reproduces every
dev/prod difference above; `helm unittest .` (4 assertions, HPA
present/absent + ConfigMap key-quoting) passes; a real `helm install`
followed by `helm upgrade` from dev values to prod values on the same
release correctly added the HPA (confirmed via `kubectl get hpa`); `grep
-ri password templates/ values*.yaml` shows no literal secret values
anywhere in the chart.
