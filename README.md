# Helm Charts: Zero to Hero

A two-day, instructor-led training that takes engineers who already know Kubernetes
and makes them productive, confident Helm users — from `helm install` on day one to
authoring production-grade charts, GitOps pipelines, and multi-environment release
strategies by the end of day two.

## Who this is for

You already know Kubernetes: Pods, Deployments, Services, ConfigMaps, Secrets,
Ingress, namespaces, `kubectl`. This course does **not** re-teach Kubernetes. It
assumes that knowledge and goes straight into how Helm packages, templates,
configures, and releases Kubernetes applications.

## Format

- **Duration:** 2 days, 4–6 hours/day (real total ≈ 9–11 hours of instruction + labs)
- **Style:** ~40% lecture/demo, ~60% hands-on labs and a real-world project
- **Prerequisites:**
  - Working knowledge of core Kubernetes objects and `kubectl`
  - A local Kubernetes cluster (kind, minikube, k3d, or Docker Desktop Kubernetes)
  - `helm` v3.x, `kubectl`, `git`, and a text editor installed (see
    [day1/labs/lab01-installation](day1/labs/lab01-installation/README.md))
- **Environment:** Everything in this repo is self-contained. Labs run against your
  own local cluster — no cloud account required (an optional bonus lab touches OCI
  registries and CI/CD against GitHub Actions).

## How this repo is organized

```
helm-zero-to-hero/
├── day1/                  Day 1 lecture notes + labs (fundamentals)
├── day2/                  Day 2 lecture notes + labs (advanced + operations)
├── projects/              4 real-world capstone projects
├── cheatsheet/            One-page Helm command/reference cheatsheet
├── resources/             Curated further reading & links
└── slides/                Slide-deck outline you can drop into Keynote/Slides/Reveal.js
```

Each numbered lecture file (`day1/01-...md`, `day2/07-...md`, ...) is meant to be
taught in order — each builds on the previous one's vocabulary. Every lecture file
ends with a pointer to its matching lab. Labs have a `README.md` with objectives and
step-by-step instructions, a `starter/` directory to work from, and a `solution/`
directory to compare against — never look at `solution/` before attempting the lab.

## Course Schedule

### Day 1 — Helm Fundamentals (~5 hrs)

| Time | Topic | Material |
|---|---|---|
| 0:00–0:30 | Kickoff, why Helm, mental model | [01-introduction-to-helm](day1/01-introduction-to-helm.md) |
| 0:30–1:00 | Install & configure Helm | [02-installation-setup](day1/02-installation-setup.md) + [Lab 1](day1/labs/lab01-installation/README.md) |
| 1:00–1:45 | Helm basics: repos, install, upgrade, rollback, uninstall | [03-helm-basics](day1/03-helm-basics.md) + [Lab 2](day1/labs/lab02-first-release/README.md) |
| 1:45–2:00 | Break | |
| 2:00–2:45 | Anatomy of a chart | [04-chart-anatomy](day1/04-chart-anatomy.md) + [Lab 3](day1/labs/lab03-explore-public-chart/README.md) + [Lab 4](day1/labs/lab04-build-custom-chart/README.md) |
| 2:45–3:45 | Templating deep dive (Go templates, Sprig, control flow) | [05-templating-deep-dive](day1/05-templating-deep-dive.md) + [Lab 5](day1/labs/lab05-templating/README.md) |
| 3:45–4:00 | Break | |
| 4:00–4:45 | Values, overrides, and precedence | [06-values-and-overrides](day1/06-values-and-overrides.md) + [Lab 6](day1/labs/lab06-values-overrides/README.md) |
| 4:45–5:00 | Recap + Q&A | |

### Day 2 — Advanced Helm & Real-World Delivery (~5.5 hrs)

| Time | Topic | Material |
|---|---|---|
| 0:00–0:45 | Dependencies & subcharts | [07-dependencies-subcharts](day2/07-dependencies-subcharts.md) + [Lab 7](day2/labs/lab07-subcharts/README.md) |
| 0:45–1:30 | Hooks & release lifecycle | [08-hooks](day2/08-hooks.md) + [Lab 8](day2/labs/lab08-hooks/README.md) |
| 1:30–1:45 | Break | |
| 1:45–2:15 | Repositories & OCI registries | [09-repositories-oci](day2/09-repositories-oci.md) + [Lab 9](day2/labs/lab09-oci-registry/README.md) |
| 2:15–2:45 | Testing & linting charts | [10-testing-linting](day2/10-testing-linting.md) + [Lab 10](day2/labs/lab10-testing-linting/README.md) |
| 2:45–3:00 | Break | |
| 3:00–3:30 | Packaging, versioning, publishing | [11-packaging-publishing](day2/11-packaging-publishing.md) + [Lab 11](day2/labs/lab11-packaging-publishing/README.md) |
| 3:30–4:15 | CI/CD & GitOps with Helm | [12-cicd-gitops](day2/12-cicd-gitops.md) + [Lab 12](day2/labs/lab12-cicd-pipeline/README.md) |
| 4:15–4:45 | Production best practices & security | [13-best-practices-security](day2/13-best-practices-security.md) |
| 4:45–5:30 | **Capstone project time** | [projects/](projects/README.md) |

> The 4 capstone projects are sized to be started in class and finished as
> take-home work — pick 1–2 to complete live depending on how much of the
> 4–6 hr window remains, and assign the rest as follow-up.

## Learning outcomes

By the end of day 2, learners will be able to:

1. Explain what Helm is, why it exists, and how it differs from raw manifests/`kustomize`
2. Install, upgrade, rollback, and uninstall releases confidently and safely
3. Read and write chart templates using Go templating + Sprig functions
4. Design a values.yaml schema with validation (`values.schema.json`)
5. Compose charts from subcharts/dependencies (umbrella charts)
6. Use hooks to sequence jobs around a release (pre-install migrations, post-install smoke tests)
7. Lint, template-render, and test charts before shipping them
8. Package and publish charts to both classic and OCI-based registries
9. Wire Helm into a CI/CD pipeline and a GitOps workflow (Argo CD / Flux)
10. Apply security and production hardening practices to charts and releases

## Getting started

```bash
git clone <this-repo-url> helm-zero-to-hero
cd helm-zero-to-hero
open day1/00-agenda.md   # or just start reading in your editor
```

Start with [day1/00-agenda.md](day1/00-agenda.md).
