# Capstone Projects

Four projects, each exercising a different real-world Helm workflow end to
end. They build on each other loosely (Project 2 reuses Project 1's chart;
Project 3 reuses Project 1's chart + Lab 12's pipeline) but each has a
standalone README and can be tackled independently.

Unlike the Day 1/Day 2 labs (which walk you through one concept at a time
with starter/solution pairs), these are scoped like real work tickets: a
brief, requirements, acceptance criteria, and a full reference solution to
compare against once you've built your own. Expect each to take longer than
a lab — they're designed to be started in class and finished as take-home
work.

| # | Project | Primarily exercises |
|---|---|---|
| 1 | [Multi-Tier Application Chart](project01-multitier-app/README.md) | Subcharts, values design, health checks, hooks, `helm test` |
| 2 | [Multi-Environment Deployment with Helmfile](project02-multienv-helmfile/README.md) | Values layering at scale, managing many releases declaratively |
| 3 | [CI/CD + GitOps Deployment](project03-cicd-gitops/README.md) | GitHub Actions pipeline, Argo CD `Application`, push vs. pull delivery |
| 4 | [Migrate Raw Manifests to a Production Chart](project04-migrate-manifests/README.md) | Chart authoring from scratch, semver discipline, production hardening |

## Suggested order

If you're doing all four: **1 → 4 → 2 → 3**. Project 1 gives you a chart to
reuse in Projects 2 and 3, but Project 4 (which doesn't depend on Project
1's chart) is good to slot in second if Project 1 runs long, since it
revisits fundamentals rather than building on them.

## Grading yourself

Every project ends with a "Definition of Done" checklist instead of a single
pass/fail — treat it the way you would a real PR review checklist.
