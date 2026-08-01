# Project 3 — CI/CD + GitOps Deployment

**Scenario:** Project 1's `webshop` chart needs an actual delivery
pipeline, not just `helm install` run by hand. You'll build **both** models
covered in [12-cicd-gitops.md](../../day2/12-cicd-gitops.md) for the same chart and compare them directly,
rather than just reading about the difference.

**Time:** ~60 min for the push-based half (fully runnable locally without
GitHub); the GitOps half is read-and-reason-through unless you have access
to a cluster with Argo CD/Flux installed (a stretch goal, not required).

## Part A — Push-based: `.github/workflows/deploy.yml`

A complete 3-job pipeline: `lint-and-unittest` → `deploy-dev` (auto) →
`deploy-prod` (also gated behind a GitHub **Environment**, where you'd
configure a required reviewer for a real manual approval gate).

### Task 1 — Reproduce every job locally

None of this needs GitHub — run exactly what CI runs:

```bash
CHART_PATH=../project01-multitier-app/charts/webshop

helm dependency update "$CHART_PATH"
helm lint "$CHART_PATH" --with-subcharts --strict
for env in dev staging prod; do
  helm template "$CHART_PATH" -f "$CHART_PATH/values-$env.yaml" > /dev/null && echo "$env OK"
done

helm upgrade --install webshop-dev "$CHART_PATH" \
  --namespace webshop-dev --create-namespace \
  -f "$CHART_PATH/values-dev.yaml" \
  --set backend.image.tag=latest \
  --atomic --wait --timeout 5m
helm test webshop-dev --namespace webshop-dev
```

(`--set backend.image.tag=latest` here stands in for `${{ github.sha }}` —
in the real pipeline every deploy is pinned to the exact commit that
triggered it, never a floating tag; see [12-cicd-gitops.md §12.6](../../day2/12-cicd-gitops.md#126-choosing-image-tags-the-cicd--helm-handoff).)

### Task 2 — Trace the gating

Read the workflow file and answer:
1. Why is `lint-and-unittest` a separate job from `deploy-dev`, with
   `needs:`, instead of steps in one job?
2. What does `environment: prod` (a **GitHub Environment**, distinct from
   the app's own environment concept) let you configure that a plain job
   can't?
3. If `deploy-dev`'s `helm test` step fails, does `deploy-prod` run? Why —
   trace the `needs:` chain.

## Part B — GitOps: `argocd/*.yaml` and `flux/webshop-dev-helmrelease.yaml`

These manifests are **real and schema-correct**, but deliberately not
applied as part of this project — they need Argo CD or Flux actually
installed in a cluster, which is beyond what this training repo sets up for
you. Read them alongside [12-cicd-gitops.md §12.3–12.4](../../day2/12-cicd-gitops.md#123-gitops-argo-cd).

### Task 3 — Compare, side by side

Fill in this table from what you read (not from the lecture text — from the
actual YAML in this project):

| | Push (`deploy.yml`) | GitOps (`argocd/*.yaml`) |
|---|---|---|
| What triggers a deploy? | | |
| Where do cluster credentials live? | | |
| How does dev differ from prod in this project's config? | | |
| What happens if someone runs `kubectl edit deployment` directly against a GitOps-managed release? | | |

### Task 4 — Spot the deliberate asymmetry

`argocd/webshop-prod-application.yaml` is missing the
`syncPolicy.automated` block that `webshop-dev-application.yaml` and
`webshop-staging-application.yaml` both have. Explain in your own words
what this changes about how a prod deploy actually happens, and why a team
might deliberately want dev/staging to be different from prod in exactly
this way, referencing what you found in Part A Task 2 about the pipeline's
own `environment: prod` gate — two different mechanisms achieving a similar
goal.

## Stretch goal — actually run the GitOps half

If you have (or can spin up) a cluster with Argo CD installed:

```bash
# fork this repo first, update repoURL in the argocd/*.yaml files to your fork
kubectl apply -f argocd/webshop-dev-application.yaml
argocd app sync webshop-dev      # or watch it auto-sync if you kept syncPolicy.automated
argocd app get webshop-dev
```

Then make a change directly against the live Deployment
(`kubectl scale deployment webshop-dev-frontend --replicas=5 -n
webshop-dev`) and watch Argo CD's `selfHeal: true` revert it — this is the
single most concrete demonstration of what "GitOps" actually buys you over
push-based CI/CD.

## Definition of Done

- [ ] All of Part A's commands run successfully against your local cluster
- [ ] You can answer all 3 of Task 2's questions correctly, citing the workflow file
- [ ] Task 3's comparison table is filled in accurately
- [ ] Task 4's explanation correctly connects the Argo CD asymmetry to the pipeline's own prod gate
- [ ] (Stretch) You've watched Argo CD's `selfHeal` revert a manual `kubectl` change
