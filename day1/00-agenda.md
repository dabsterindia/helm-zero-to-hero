# Day 1 Agenda — Helm Fundamentals

**Goal for today:** by the end of day 1 you can install/upgrade/rollback a
real Helm release, read any third-party chart's source and understand it, and
write your own simple chart from scratch, including templating and values.

You already know Kubernetes. Today is entirely about the packaging and
templating layer Helm adds on top of it.

## Schedule (~5 hours)

1. **[Introduction to Helm](01-introduction-to-helm.md)** (30 min) — the problem
   Helm solves, core concepts (chart, release, repository), Helm 2 vs 3
2. **[Installation & Setup](02-installation-setup.md)** (30 min) —
   → [Lab 1: Install Helm](labs/lab01-installation/README.md)
3. **[Helm Basics](03-helm-basics.md)** (45 min) — repos, `install`,
   `upgrade`, `rollback`, `uninstall`, release history
   → [Lab 2: Your First Release](labs/lab02-first-release/README.md)
4. *Break* (15 min)
5. **[Chart Anatomy](04-chart-anatomy.md)** (45 min) — `Chart.yaml`,
   `values.yaml`, `templates/`, `_helpers.tpl`, `NOTES.txt`
   → [Lab 3: Explore a Public Chart](labs/lab03-explore-public-chart/README.md)
   → [Lab 4: Build Your First Chart](labs/lab04-build-custom-chart/README.md)
6. **[Templating Deep Dive](05-templating-deep-dive.md)** (60 min) — Go
   templates, Sprig functions, pipelines, control structures, named templates
   → [Lab 5: Templating Exercises](labs/lab05-templating/README.md)
7. *Break* (15 min)
8. **[Values & Overrides](06-values-and-overrides.md)** (45 min) — precedence
   order, `--set`, `-f`, global values, environment-specific overrides
   → [Lab 6: Multi-Environment Values](labs/lab06-values-overrides/README.md)
9. Recap + Q&A (15 min)

## Checkpoint before Day 2

You should be comfortable with:

- [ ] Running `helm install/upgrade/rollback/uninstall` without looking anything up
- [ ] Explaining what each file in a chart's `templates/` directory does
- [ ] Reading `{{ }}` template expressions, `range`, `if/else`, and pipelines
- [ ] Explaining values precedence from memory
- [ ] Writing a values-driven Deployment + Service + Ingress chart from scratch

If any of these feel shaky, revisit the matching lab before day 2 — everything
in day 2 assumes this is second nature.
