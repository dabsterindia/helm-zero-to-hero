# 11. Packaging, Versioning & Publishing

## 11.1 Semantic versioning discipline for `Chart.yaml: version`

Chart `version` is the contract consumers of your chart depend on — treat
semver bumps as seriously as you would for a library:

| Change | Bump |
|---|---|
| Bugfix in a template, no values.yaml schema change | **patch** (1.2.0 → 1.2.1) |
| New optional feature/values key, backward compatible (old values files still work unmodified) | **minor** (1.2.1 → 1.3.0) |
| Renamed/removed a values key, changed a default in a way that changes behavior, restructured templates in a breaking way | **major** (1.3.0 → 2.0.0) |
| App code changed but chart templates/values didn't | Bump `appVersion` only, **not** `version` — though in practice most teams bump both together for traceability |

Document breaking changes in the chart's own `CHANGELOG.md` or README —
consumers pinning `version: "1.x.x"` ranges (see [07-dependencies-subcharts.md](07-dependencies-subcharts.md#72-declaring-dependencies))
need to know when a major bump requires them to update their values files.

## 11.2 `helm package`

```bash
helm package ./mychart                          # -> mychart-1.2.0.tgz in current dir
helm package ./mychart -d ./dist                 # output to a specific directory
helm package ./mychart --version 1.2.1 --app-version 2.3.0   # override Chart.yaml at package time (handy in CI)
```

`.helmignore` (same syntax as `.gitignore`) controls what's excluded from
the package — keep test fixtures, CI config, and docs assets out of the
shipped artifact:

```
# .helmignore
.git/
.github/
*.md
tests/fixtures/
ci/
```

## 11.3 Signing & provenance (`helm package --sign`)

For anything distributed beyond your own trusted CI pipeline, sign
packages so consumers can verify a chart hasn't been tampered with:

```bash
gpg --full-generate-key                     # one-time: create a signing key
helm package ./mychart --sign --key 'Your Name' --keyring ~/.gnupg/secring.gpg
# produces mychart-1.2.0.tgz AND mychart-1.2.0.tgz.prov (provenance file)
```

Consumers verify before install:

```bash
helm install myapp ./mychart-1.2.0.tgz --verify --keyring ~/.gnupg/pubring.gpg
```

In practice, most internal-only charts skip GPG signing and instead rely on
registry-level access control + CI provenance (only CI can push to the
registry, and the registry itself is access-controlled) — reserve chart
signing for charts distributed outside your trust boundary (public/open
source, or across org boundaries).

## 11.4 Publishing to a classic HTTP repo

```bash
helm package ./mychart -d ./dist
cd ./dist
helm repo index . --url https://charts.example.com          # (re)generates index.yaml for everything in this dir
# if you already have a hosted index.yaml, merge into it instead of overwriting:
helm repo index . --url https://charts.example.com --merge ./existing-index.yaml
# then sync ./dist (the .tgz files + index.yaml) to your static host (S3, GitHub Pages, etc.)
```

Tools like **ChartMuseum** automate this entirely — `helm cm-push
mychart-1.2.0.tgz mycompany` (via the `helm-push` plugin) uploads and
regenerates the index server-side, no manual `index.yaml` merging.

## 11.5 Publishing to an OCI registry

```bash
helm registry login registry.example.com

helm package ./mychart -d ./dist
helm push ./dist/mychart-1.2.0.tgz oci://registry.example.com/charts

# consumers then install with:
helm install myapp oci://registry.example.com/charts/mychart --version 1.2.0
```

No separate index step — the registry itself is the index; `helm push`
uploads the chart as an OCI artifact tagged with its version, exactly like
`docker push`.

## 11.6 A typical CI publish job (GitHub Actions)

```yaml
# .github/workflows/release-chart.yml
name: Release Helm Chart
on:
  push:
    tags: ["chart-v*"]

jobs:
  publish:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: azure/setup-helm@v4
        with:
          version: v3.15.0

      - run: helm lint ./mychart --strict
      - run: helm dependency build ./mychart

      - name: Package
        run: helm package ./mychart -d ./dist

      - name: Login to registry
        run: echo "${{ secrets.REGISTRY_PASSWORD }}" | helm registry login registry.example.com -u ${{ secrets.REGISTRY_USER }} --password-stdin

      - name: Push
        run: |
          CHART=$(ls ./dist/*.tgz)
          helm push "$CHART" oci://registry.example.com/charts
```

Tag-triggered releases (`chart-v1.2.0`) keep chart publishing decoupled from
application deploys — you control exactly when a new chart version becomes
available to consumers, separate from any specific environment's rollout.
We build a fuller version of this pipeline, including the lint/test stage
from [10-testing-linting.md](10-testing-linting.md), in [Lab 12](labs/lab12-cicd-pipeline/README.md) and [Project 3](../projects/project03-cicd-gitops/README.md).

## 11.7 README conventions consumers actually rely on

At minimum, every published chart's README should document:

- What it deploys and any prerequisites (e.g. "requires cert-manager
  already installed for the `ingress.tls` option to work")
- The full `values.yaml` reference — a table of every key, default, and
  description (tools like `helm-docs` generate this automatically from
  comments in `values.yaml`)
- Upgrade notes for any breaking major version change
- How to install: `helm repo add` / `oci://` instructions, minimal example

```bash
# helm-docs auto-generates the values table from values.yaml comments
helm plugin install https://github.com/norwoodj/helm-docs   # actually a standalone binary, see its README
helm-docs --chart-search-root=./mychart
```

---
**Lab time:** [Lab 11 — Package, Sign, Publish](labs/lab11-packaging-publishing/README.md)

**Next:** [12-cicd-gitops.md](12-cicd-gitops.md)
