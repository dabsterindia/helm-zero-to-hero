# 9. Repositories & OCI Registries

## 9.1 Two ways to distribute charts

| | Classic HTTP(S) chart repo | OCI registry |
|---|---|---|
| What it is | A static file server hosting packaged `.tgz` charts + an `index.yaml` | Any OCI-compliant container registry (Docker Hub, ECR, GHCR, ACR, Harbor...) storing charts as OCI artifacts |
| Add with | `helm repo add name https://...` | No `repo add` step — reference `oci://` URLs directly |
| Auth | Basic auth / custom headers via repo config | Standard registry auth (`helm registry login`, same creds as `docker login`) |
| Discovery | `helm search repo`, index.yaml lists all versions | No built-in index/search — you must know the exact chart name+tag |
| Status | Long-standing, still very common (Bitnami, most public charts) | The direction Helm/the ecosystem is moving — since Helm 3.8, OCI support is stable and default-on |

You'll use both in the real world. Public charts (Bitnami, ingress-nginx,
cert-manager) are still mostly classic repos; **internal, organization-owned
charts increasingly live in OCI registries**, often the same registry
already hosting your container images.

## 9.2 Classic repo: how `index.yaml` works

A chart repo is nothing more than a directory of `.tgz` files plus one
`index.yaml` listing them, served over plain HTTP(S):

```yaml
# index.yaml (simplified)
apiVersion: v1
entries:
  webshop:
    - name: webshop
      version: 1.2.0
      appVersion: "2.3.1"
      created: "2026-01-15T10:00:00Z"
      digest: sha256:...
      urls:
        - https://charts.example.com/webshop-1.2.0.tgz
    - name: webshop
      version: 1.1.0
      urls:
        - https://charts.example.com/webshop-1.1.0.tgz
```

`helm repo add` fetches and caches this file; `helm repo update` refreshes
it; `helm search repo`/`helm install` read from the cached copy. Hosting
one is genuinely just "put files on an HTTP server" — GitHub Pages, S3 +
CloudFront, GitLab Pages, and dedicated tools like **ChartMuseum** (which
auto-generates and maintains `index.yaml` for you as you push charts) are
all common choices.

```bash
helm repo add mycompany https://charts.mycompany.com
helm repo update
helm search repo mycompany/
helm install app mycompany/webshop --version 1.2.0
```

## 9.3 OCI registries

Since Helm 3.8, `oci://` references work without any `repo add` step —
Helm talks to the registry directly using the same OCI Distribution Spec
container images use:

```bash
# Login (same mechanism/creds as `docker login`)
helm registry login registry.example.com -u myuser

# Install/pull straight from an OCI reference
helm install app oci://registry.example.com/charts/webshop --version 1.2.0
helm pull oci://registry.example.com/charts/webshop --version 1.2.0
helm show values oci://registry.example.com/charts/webshop --version 1.2.0

# Logout when done
helm registry logout registry.example.com
```

Note there's **no `helm search`** against an OCI registry — you must know
the exact chart path and version (or query the registry's own API/UI, e.g.
GHCR's package page or ECR's console).

## 9.4 Common OCI registries you'll actually use

| Registry | Reference format |
|---|---|
| GitHub Container Registry | `oci://ghcr.io/<org>/<chart>` |
| Amazon ECR | `oci://<account>.dkr.ecr.<region>.amazonaws.com/<chart>` |
| Azure ACR | `oci://<registry>.azurecr.io/helm/<chart>` |
| Google Artifact Registry | `oci://<region>-docker.pkg.dev/<project>/<repo>/<chart>` |
| Docker Hub | `oci://registry-1.docker.io/<namespace>/<chart>` |
| Harbor (self-hosted) | `oci://harbor.example.com/<project>/<chart>` |

Auth for cloud registries typically piggybacks on the cloud CLI's existing
credential helper (e.g. `aws ecr get-login-password | helm registry login
--username AWS --password-stdin ...`) — same pattern as Docker.

## 9.5 Artifact Hub — discovery across the whole ecosystem

[artifacthub.io](https://artifacthub.io) indexes charts from thousands of
public repositories (both classic and OCI) — this is what `helm search hub`
queries:

```bash
helm search hub wordpress
helm search hub cert-manager --max-col-width 80
```

When evaluating a third-party chart for production use, check its Artifact
Hub page for: verified publisher badge, security report / CVE scan
results, last-updated date, and README quality — treat an abandoned or
unmaintained chart the same way you'd treat an abandoned npm/PyPI package.

## 9.6 Choosing where to publish your own charts

Practical guidance for a team standing this up for the first time:

- **Already have a container registry with OCI support (ECR/GHCR/ACR/GAR)?**
  Push charts there too — one registry, one auth story, one place to manage
  retention/access policy for both images and charts.
- **Need public, anonymous, zero-infra hosting for an open-source chart?**
  GitHub Pages + `helm package`/`index.yaml` (classic repo) remains the
  simplest zero-cost option, or publish to Artifact Hub via a GitHub OCI
  registry.
- **Need a full chart-repo UI with RBAC, chart signing, vulnerability
  scanning?** Harbor supports both classic and OCI chart hosting with a
  full web UI.

We'll actually publish a chart both ways in [Lab 9](labs/lab09-oci-registry/README.md) and
[11-packaging-publishing.md](11-packaging-publishing.md).

---
**Lab time:** [Lab 9 — Push/Pull a Chart via OCI](labs/lab09-oci-registry/README.md)

**Next:** [10-testing-linting.md](10-testing-linting.md)
