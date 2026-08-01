# Helm Cheatsheet

One page, organized by workflow rather than alphabetically. Cross-references
point back into the course for the full explanation.

## Setup

```bash
helm version --short                                    # confirm v3.x or v4.x
helm repo add <name> <url>                               # classic repo
helm repo update
helm search repo <term>                                   # search added repos
helm search hub <term>                                     # search Artifact Hub
helm registry login <host> -u <user> --password-stdin        # OCI registry auth
```
→ [day1/02](../day1/02-installation-setup.md), [day2/09](../day2/09-repositories-oci.md)

## Release lifecycle

```bash
helm install <release> <chart> [-f values.yaml] [--set k=v]
helm upgrade <release> <chart> [-f values.yaml]
helm upgrade --install <release> <chart>          # idempotent — the CI/CD default
helm rollback <release> [<revision>]
helm uninstall <release> [--keep-history]

helm list [-A]
helm status <release>
helm history <release>
helm get values|manifest|notes|all <release>
```

Production-safe upgrade:
```bash
helm upgrade --install <release> <chart> -f values.yaml \
  --wait --timeout 5m --atomic          # Helm 4: --rollback-on-failure
```
→ [day1/03](../day1/03-helm-basics.md)

## Rendering & debugging (no cluster needed)

```bash
helm template <release> <chart> [-f values.yaml] [--debug]
helm template <release> <chart> -s templates/deployment.yaml   # one file only
helm show values <chart>
helm install <release> <chart> --dry-run=client --debug        # Helm 4: value required
helm install <release> <chart> --dry-run=server                # talks to the API server
```
→ [day1/04](../day1/04-chart-anatomy.md), [day1/05](../day1/05-templating-deep-dive.md)

## Values precedence (low → high)

1. Chart's own `values.yaml`
2. Parent chart's values (for subcharts)
3. `-f`/`--values` files, in the order given (later wins)
4. `--set`/`--set-string`/`--set-json`/`--set-file`, in order given
5. `--set` always beats `-f`, regardless of flag order

```bash
--set replicaCount=3
--set image.tag=v1.2.3
--set 'ingress.hosts[0].host=example.com'    # QUOTE brackets — zsh globs them unquoted
--set-string image.tag=1.0                    # avoid numeric-string coercion surprises
--set-file config=./nginx.conf
--set-json 'resources={"limits":{"cpu":"500m"}}'
```
→ [day1/06](../day1/06-values-and-overrides.md)

## Templating quick reference

```gotemplate
{{ .Values.foo }}                      {{/* value lookup */}}
{{ .Release.Name }} {{ .Chart.Name }} {{ .Chart.AppVersion }}
{{ .Values.tag | default .Chart.AppVersion }}
{{- if .Values.x }} ... {{- end }}
{{- range $k, $v := .Values.map }} ... {{- end }}
{{- with .Values.resources }} ... {{- end }}   {{/* skips block if empty/nil */}}
{{ include "chart.labels" . | nindent 4 }}     {{/* named template — use include, never `template` */}}
{{ toYaml .Values.resources | nindent 12 }}    {{/* pass-through blob */}}
{{ required "msg" .Values.x }}                 {{/* fail loudly if missing */}}
```
Remember: inside `range`/`with`, `.` is rebound — use `$` for the root context.
→ [day1/05](../day1/05-templating-deep-dive.md)

## Dependencies / subcharts

```bash
helm dependency update .     # fetch into charts/, write Chart.lock
helm dependency build .      # reproducible fetch from Chart.lock (use in CI)
helm dependency list .
helm lint . --with-subcharts
```
`condition: x.enabled` / `tags: [group]` toggle subcharts on/off.
`global:` values are visible to every subchart unmodified.
→ [day2/07](../day2/07-dependencies-subcharts.md)

## Hooks

```yaml
annotations:
  "helm.sh/hook": pre-install,pre-upgrade   # or post-*, pre/post-rollback, pre/post-delete, test
  "helm.sh/hook-weight": "0"                 # lower runs first
  "helm.sh/hook-delete-policy": before-hook-creation,hook-succeeded
```
→ [day2/08](../day2/08-hooks.md)

## Testing & linting

```bash
helm lint . [--strict] [--with-subcharts] [-f values.yaml]
helm template . | kubeconform -strict -summary
helm unittest .                    # helm-unittest plugin — template-logic unit tests
helm test <release>                 # runs `helm.sh/hook: test` resources against a live install
```
→ [day2/10](../day2/10-testing-linting.md)

## Packaging & publishing

```bash
helm package ./chart -d ./dist [--version X --app-version Y] [--sign --key ... --keyring ...]
helm repo index ./dist --url https://... [--merge existing-index.yaml]   # classic repo
helm push ./dist/chart-X.tgz oci://registry/charts                        # OCI
helm pull oci://registry/charts/name --version X -d ./dir                  # target dir must already exist
```
→ [day2/11](../day2/11-packaging-publishing.md)

## Plugins used in this course

```bash
helm plugin install https://github.com/helm-unittest/helm-unittest --verify=false
helm plugin list
```

## Common gotchas (all hit for real while building this course)

| Symptom | Cause | Fix |
|---|---|---|
| `no matches found: ingress.hosts[0]...` | zsh globs unquoted `[` `]` | quote the whole `--set` arg |
| `nil pointer evaluating interface {}.X` on `.Values.global.X` | subchart linted standalone has no `global:` key at all | default `global: {}` in every subchart's own `values.yaml` |
| Job name collision on 2nd `helm upgrade` | missing `before-hook-creation` delete policy | add it |
| Successful hook Job vanishes before you can `kubectl logs` it | `hook-succeeded` in delete policy | drop it while debugging; add back for production tidiness |
| `--set x=false` type-errors instead of running | bare `false`/`true`/numbers are parsed as their real YAML type, not strings | use `--set-string` |
| `wrong type for value; expected bool; got string` from `ternary` | piped a value into `ternary` — pipe target lands in the **condition** slot, which must be a real bool | wrap in `ne`/`eq`/`not` first |
| `helm pull -d <dir>` fails with a weird temp-file error | target directory doesn't exist yet | `mkdir -p` it first |
