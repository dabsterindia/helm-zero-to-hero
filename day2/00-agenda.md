# Day 2 Agenda — Advanced Helm & Real-World Delivery

**Goal for today:** move from "I can write a chart" to "I can operate Helm in
a real team": compose multi-service applications, sequence release steps
with hooks, ship charts through a registry, test them automatically, and
wire the whole thing into CI/CD and GitOps. We close with a block of
hands-on capstone projects that combine everything from both days.

## Schedule (~5.5 hours)

1. **[Dependencies & Subcharts](07-dependencies-subcharts.md)** (45 min) —
   umbrella charts, `Chart.yaml` dependencies, conditions/tags, `global` values
   → [Lab 7: Build an Umbrella Chart](labs/lab07-subcharts/README.md)
2. **[Hooks](08-hooks.md)** (45 min) — hook types, weights, `helm.sh/hook-delete-policy`
   → [Lab 8: DB Migration via pre-upgrade Hook](labs/lab08-hooks/README.md)
3. *Break* (15 min)
4. **[Repositories & OCI Registries](09-repositories-oci.md)** (30 min) —
   classic index-based repos vs. OCI, publishing, auth
   → [Lab 9: Push/Pull a Chart via OCI](labs/lab09-oci-registry/README.md)
5. **[Testing & Linting](10-testing-linting.md)** (30 min) — `helm lint`,
   `helm template` in CI, `helm test`, `helm unittest` plugin, `kubeconform`
   → [Lab 10: Write Chart Tests](labs/lab10-testing-linting/README.md)
6. *Break* (15 min)
7. **[Packaging & Publishing](11-packaging-publishing.md)** (30 min) —
   semver discipline, `helm package`, signing/provenance, chart repo hosting
   → [Lab 11: Package, Sign, Publish](labs/lab11-packaging-publishing/README.md)
8. **[CI/CD & GitOps](12-cicd-gitops.md)** (45 min) — GitHub Actions pipeline,
   Argo CD / Flux, Helm's role in each model
   → [Lab 12: A Working CI/CD Pipeline](labs/lab12-cicd-pipeline/README.md)
9. **[Production Best Practices & Security](13-best-practices-security.md)** (30 min) —
   secrets management, RBAC, chart hardening, common anti-patterns
10. **Capstone project time** (45+ min, extends as take-home) — [projects/](../projects/README.md)

## Checkpoint at end of course

You should be able to, unaided:

- [ ] Compose a multi-service application from subcharts with a shared `global` block
- [ ] Add a `pre-upgrade` hook that runs a migration Job before the rollout, with a sane delete policy
- [ ] Push a chart to an OCI registry and install directly from it
- [ ] Explain what `helm lint`, `helm template`, and `helm test` each catch that the others don't
- [ ] Bump a chart's semver correctly for a breaking values.yaml change vs. a bugfix
- [ ] Describe how Helm fits into a push-based CI/CD pipeline vs. a GitOps pull-based model
- [ ] List at least 5 concrete production-hardening changes you'd make to a chart before shipping it

If any box is unchecked, that's exactly what the capstone projects are for —
pick the project that exercises the gap.
