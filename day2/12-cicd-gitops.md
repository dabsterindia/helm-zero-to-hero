# 12. CI/CD & GitOps with Helm

## 12.1 Two fundamentally different delivery models

| | Push-based CI/CD | GitOps (pull-based) |
|---|---|---|
| Who triggers the deploy | CI pipeline runs `helm upgrade` directly against the cluster | An in-cluster controller (Argo CD, Flux) notices Git changed and reconciles |
| Cluster credentials | CI system holds cluster credentials/kubeconfig | Nothing outside the cluster holds cluster credentials — the controller runs inside it |
| Source of truth | Whatever the last pipeline run applied (can drift if someone `kubectl edit`s directly) | Git, continuously reconciled — manual drift gets reverted automatically |
| Rollback | Re-run the pipeline for a previous commit/`helm rollback` | `git revert` — the controller reconciles back automatically |
| Helm's role | Called directly as a CLI step in the pipeline | Either the controller shells out to Helm internally, or you use Helm only to *render* and let the controller apply plain manifests |

Both are legitimate, widely used in production. Push-based is simpler to
reason about and set up first; GitOps adds real operational benefits
(drift detection, audit trail, no long-lived cluster credentials outside
the cluster) at the cost of more moving parts. Many teams start with the
former and migrate to the latter as the number of services/clusters grows.

## 12.2 Push-based: `helm upgrade --install` in a pipeline

The pattern from [day1/03-helm-basics.md §3.3](../day1/03-helm-basics.md#33-upgrading-a-release), made CI-safe:

```yaml
# .github/workflows/deploy.yml (simplified — see Lab 12 / Project 3 for the full version)
name: Deploy
on:
  push:
    branches: [main]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: azure/setup-helm@v4
        with: { version: v3.15.0 }

      - name: Configure cluster access
        uses: azure/k8s-set-context@v4
        with:
          kubeconfig: ${{ secrets.KUBE_CONFIG }}

      - name: Lint & template-validate
        run: |
          helm lint ./charts/webshop --strict
          helm template ./charts/webshop -f ./charts/webshop/values-prod.yaml | kubeconform -strict

      - name: Deploy
        run: |
          helm upgrade --install webshop ./charts/webshop \
            --namespace webshop --create-namespace \
            -f ./charts/webshop/values-prod.yaml \
            --set image.tag=${{ github.sha }} \
            --atomic --wait --timeout 5m

      - name: Smoke test
        run: helm test webshop --namespace webshop
```

Key production-safety choices, all covered earlier in the course:
`--atomic --wait` ([day1/03 §3.6](../day1/03-helm-basics.md#36---atomic-and---wait--production-safe-upgrades)), lint+template-validate as a gate
([10-testing-linting.md](10-testing-linting.md)), `helm test` as a post-deploy check ([10-testing-linting.md §10.5](10-testing-linting.md#105-layer-5--helm-test-post-install-smoke-tests-in-cluster)),
image tag pinned to the commit SHA rather than a floating tag (same
principle as [day1/06 Lab 6's prod values](../day1/labs/lab06-values-overrides/README.md)).

## 12.3 GitOps: Argo CD

Argo CD (or Flux) runs **inside the cluster**, watches a Git repo, and
continuously reconciles cluster state to match what's declared there — no
CI pipeline ever needs a cluster kubeconfig. An `Application` resource
tells Argo CD where to find a chart and which values to use:

```yaml
# argocd/webshop-application.yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: webshop-prod
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/mycompany/webshop-charts.git
    targetRevision: main
    path: charts/webshop
    helm:
      valueFiles:
        - values-prod.yaml
      parameters:
        - name: image.tag
          value: "1.4.2"
  destination:
    server: https://kubernetes.default.svc
    namespace: webshop
  syncPolicy:
    automated:
      prune: true       # remove resources deleted from the chart
      selfHeal: true      # revert manual kubectl edits back to Git's declared state
    syncOptions:
      - CreateNamespace=true
```

The deployment "trigger" is now `git push` (or an automated commit bumping
`image.tag`/a values file from your image-build pipeline) — Argo CD notices
the repo changed, renders the chart itself (it has native Helm support, no
`helm` CLI invocation needed on your part), and applies the diff.

Rollback in this model is `git revert` + push, or clicking "rollback" in
Argo CD's UI (which itself just re-syncs to a previous Git commit's
rendered state) — Helm's own release-revision rollback (`helm rollback`)
isn't the primary mechanism anymore, since Argo CD may or may not even
invoke Helm's release-tracking machinery depending on configuration.

## 12.4 Flux (the other major GitOps controller)

Conceptually the same model, different CRDs:

```yaml
# HelmRelease (Flux)
apiVersion: helm.toolkit.fluxcd.io/v2
kind: HelmRelease
metadata:
  name: webshop
  namespace: webshop
spec:
  interval: 5m
  chart:
    spec:
      chart: ./charts/webshop
      sourceRef:
        kind: GitRepository
        name: webshop-charts
  values:
    image:
      tag: "1.4.2"
```

Flux's `HelmRelease` controller *does* drive real Helm releases under the
hood (you can still `helm list`/`helm history` and see them) — a middle
ground between "Argo CD's own internal Helm templating" and "raw CI `helm
upgrade`."

## 12.5 Where Kustomize fits in either model

Some teams use Helm purely to **render** (`helm template`) and then run
that output through Kustomize overlays for final per-environment patching,
rather than using Helm's own values-layering for everything. This is a
matter of team preference — Helm's values + subcharts can express nearly
everything Kustomize overlays can, but some organizations already have deep
Kustomize investment and bridge the two rather than fully migrating.

```bash
helm template webshop ./charts/webshop | kustomize build overlays/prod/ -
```

You are not required to pick one over the other — know that this hybrid
exists so you're not confused when you see it in an existing pipeline.

## 12.6 Choosing image tags: the CI/CD ↔ Helm handoff

The recurring question: how does a new container image built by CI end up
as a running release?

1. **CI builds and pushes an image** tagged with the commit SHA (or a
   semver git tag).
2. **CI (push model)** runs `helm upgrade --set image.tag=<sha>` directly,
   or **CI commits** the new tag into a values file in the GitOps repo
   (`image.tag: <sha>`), which the GitOps controller then picks up.
3. Avoid `latest`/floating tags in any environment you care about being able
   to reproducibly roll back — this is the same principle from
   [day1/06 §6.4](../day1/06-values-and-overrides.md#64-multi-environment-strategy-layered-values-files), it just now has a concrete CI mechanism attached to it.

---
**Lab time:** [Lab 12 — A Working CI/CD Pipeline](labs/lab12-cicd-pipeline/README.md)
**Deep dive project:** [Project 3 — CI/CD + GitOps Deployment](../projects/project03-cicd-gitops/README.md)

**Next:** [13-best-practices-security.md](13-best-practices-security.md)
