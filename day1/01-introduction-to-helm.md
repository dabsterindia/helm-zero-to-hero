# 1. Introduction to Helm

## 1.1 The problem: raw Kubernetes manifests don't scale

You already deploy to Kubernetes with `kubectl apply -f`. That works fine for
a handful of static YAML files. It breaks down fast in the real world:

- **Duplication.** Your `dev`, `staging`, and `prod` Deployments are 95%
  identical — different replica counts, image tags, resource limits. You end
  up copy-pasting YAML and hoping you didn't miss a spot.
- **No versioning of "what's running."** `kubectl apply` mutates cluster
  state, but there's no first-class record of "release v1.4.2 of the app,
  deployed at 14:02, here's exactly what changed from v1.4.1, and here's how
  to get back to it."
- **No parameterization.** Raw manifests are static text. Injecting a value
  (image tag, replica count, a feature flag) means `sed`, Kustomize overlays,
  or hand-editing files before every deploy.
- **No packaging/distribution story.** How do you hand your "install
  PostgreSQL with these 12 resources, in this order, with these defaults" to
  someone else as a single reusable, versioned unit? You can't `pip install`
  or `npm install` a Kubernetes application with raw YAML.
- **No lifecycle hooks.** Nothing coordinates "run a DB migration Job before
  the new Deployment rolls out" or "run a smoke test Job after."

Helm addresses all five: it's a **package manager for Kubernetes**.

## 1.2 What Helm actually is

Three core concepts — get these rock solid, everything else is built on them:

| Term | Analogy | Definition |
|---|---|---|
| **Chart** | a `.deb`/`.rpm`/npm package | A versioned, reusable bundle of Kubernetes manifest *templates* + default configuration (`values.yaml`) + metadata |
| **Release** | an installed instance of a package | A specific deployment of a chart into a cluster, with a name, revision history, and its own configuration |
| **Repository** | apt/npm registry | An HTTP(S) location (or OCI registry) serving one or more packaged charts an index can point to |

The relationship: **you `helm install` a Chart, which creates a Release.**
You can install the *same chart* many times into the same cluster (different
release names, e.g. `my-app-dev`, `my-app-canary`) or into different
namespaces/clusters, each with its own configuration.

```
        helm install <release-name> <chart> -f values.yaml
Chart  ────────────────────────────────────────────────────►  Release
(template + defaults)         + your overrides            (rendered manifests
                                                             tracked as a Secret,
                                                             with revision history)
```

Under the hood, `helm install`/`upgrade` does three things:

1. **Render** — combine the chart's Go templates with the merged values to
   produce plain Kubernetes YAML (you can do this yourself with
   `helm template`, no cluster needed).
2. **Diff & plan** — compare the rendered manifests against the previous
   release revision.
3. **Apply & record** — apply the manifests to the cluster (like `kubectl
   apply`) and store the rendered manifests + values as a new **revision**,
   persisted as a Secret in the release's namespace (`sh.helm.release.v1.<name>.v<N>`).

That revision history is what makes `helm rollback` possible — it's not
magic, it's just "re-apply the manifests from revision N."

## 1.3 Helm vs. alternatives

| Tool | What it does | How it differs from Helm |
|---|---|---|
| `kubectl apply -f` | Directly applies static YAML | No templating, no packaging, no release/rollback concept |
| **Kustomize** | Patches/overlays base YAML per environment | No templating language (patch-based, not parameterized), no packaging/distribution, no release history — often used *together* with Helm (`helm template \| kustomize build`) |
| **Helm** | Templates + packages + versions + releases | Full package manager: templating, dependency management, release lifecycle, hooks, rollback |
| Terraform / Pulumi (Helm provider) | Infra-as-code that can *call* Helm | Orchestration layer, often wraps `helm` itself rather than replacing it |

You'll meet Kustomize again in [12-cicd-gitops.md](../day2/12-cicd-gitops.md) — many GitOps
shops use Helm to *template* and Kustomize (or plain `kubectl`) to *apply*, or
increasingly, tools like Argo CD render Helm charts natively.

## 1.4 Helm 2 vs Helm 3 (know this, it comes up constantly)

You will only ever use Helm 3 in this course and in any modern job, but you
need to recognize Helm 2 baggage when you see it in old docs/blog posts:

| | Helm 2 | Helm 3 (current) |
|---|---|---|
| Server-side component | **Tiller** (a cluster-side daemon with broad RBAC — a security liability) | **Removed.** Helm is a pure client; it talks to the Kubernetes API directly using your kubeconfig's permissions |
| Release storage | ConfigMaps in Tiller's namespace | Secrets, in the **release's own namespace** |
| Namespace scoping | Releases weren't strictly namespace-scoped | Releases are properly scoped to a namespace |
| Chart repositories | `helm init` added `stable`/`incubator` by default | No default repos; you add what you need. OCI registries supported as first-class chart storage |
| 3-way merge on upgrade | No — could clobber manually-edited live state | Yes — diffs old manifest, live state, and new manifest |
| `helm template` | Limited | Full-fidelity local rendering, no cluster needed |

**Takeaway:** if a blog post or Stack Overflow answer mentions `tiller`,
`helm init --upgrade`, or `helm serve`, it's Helm 2 and you should ignore it.

> **A note on Helm 4.** Helm 4 exists and may be what `helm version` reports
> on your machine (this course was verified against both v3.15.x and
> v4.2.x). Nothing above changes — Helm 4 keeps the exact same chart format
> (`apiVersion: v2`), the same client-only architecture, the same
> templating engine, and the same core commands. The differences you'll
> actually notice are small: a handful of renamed/deprecated flags (e.g.
> `--atomic` still works but is now spelled `--rollback-on-failure`, see
> [day1/03 §3.6](03-helm-basics.md#36---atomic-and---wait--production-safe-upgrades)) and OS-native default
> config/cache paths instead of the old XDG-style ones on macOS (see
> [02-installation-setup.md §2.5](02-installation-setup.md#25-where-helm-keeps-its-state)). Everything in this course applies to
> both — run `helm version` once at the start and just be aware which one
> you're on.

## 1.5 The Helm CLI mental model

Everything you'll type boils down to a handful of verbs against
charts/releases:

```
helm install <release> <chart>      # chart -> new release
helm upgrade <release> <chart>      # chart + new values -> new revision
helm rollback <release> <revision>  # go back to a previous revision
helm uninstall <release>            # remove the release
helm list                           # what releases exist in this namespace/cluster
helm status <release>               # what's the current state
helm history <release>              # revision history
helm template <chart>               # render locally, no cluster/API calls
helm show values <chart>            # inspect a chart's default values
```

We'll use every one of these in the next lecture and lab.

---
**Next:** [02-installation-setup.md](02-installation-setup.md)
