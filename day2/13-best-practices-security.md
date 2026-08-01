# 13. Production Best Practices & Security

A closing checklist-style lecture — pull these into your own team's chart
review checklist.

## 13.1 Secrets: never in `values.yaml`

`values.yaml` and values override files typically live in Git, in plain
text. **Never** put real secrets (DB passwords, API keys, TLS private keys)
directly in a values file, `--set`, or a template's default.

Options, roughly in order of typical adoption:

| Approach | How it works |
|---|---|
| **Reference existing Secrets** (simplest) | Chart takes a `existingSecretName` value; templates reference it via `secretKeyRef`, never embed the value itself. The Secret is created out-of-band (manually, by a separate bootstrap process, or by a secrets operator). |
| **External Secrets Operator** | An in-cluster controller syncs secrets from AWS Secrets Manager / Vault / GCP Secret Manager into real Kubernetes Secrets, which your chart then references normally. |
| **Sealed Secrets (Bitnami)** | Secrets are encrypted client-side into a `SealedSecret` CRD that's safe to commit to Git — only the in-cluster controller (holding the private key) can decrypt them. |
| **helm-secrets plugin (SOPS-based)** | Encrypts values files themselves with SOPS (backed by AWS KMS/GCP KMS/PGP); decrypted transparently at `helm` invocation time via the plugin. |
| **Vault + a sidecar/CSI driver injector** | Secrets are injected directly into the Pod filesystem/env at runtime, never touching a Kubernetes Secret object at all. |

Chart-authoring pattern that supports most of the above cleanly:

```yaml
# values.yaml
database:
  existingSecret: ""          # if set, use this pre-existing Secret
  existingSecretPasswordKey: password
```

```yaml
# templates/deployment.yaml
env:
  - name: DB_PASSWORD
    valueFrom:
      secretKeyRef:
        name: {{ .Values.database.existingSecret | default (printf "%s-db" (include "webshop.fullname" .)) }}
        key: {{ .Values.database.existingSecretPasswordKey }}
```

## 13.2 RBAC: least privilege for both Helm and your workloads

- **The identity running `helm`** (a human's kubeconfig, or CI's
  service-account token) should be scoped to exactly the
  namespaces/resources it needs — Helm inherits whatever permissions that
  identity has, there's no separate Helm-level RBAC layer (this is the
  whole point of removing Tiller in Helm 3, see [day1/01 §1.4](../day1/01-introduction-to-helm.md#14-helm-2-vs-helm-3-know-this-it-comes-up-constantly)).
- **Every chart should create its own `ServiceAccount`**, `Role`, and
  `RoleBinding` scoped to only the permissions the *application* actually
  needs — never run application Pods against the `default` ServiceAccount
  or a cluster-admin-bound one.
- Gate this behind values, like every other optional resource:
  ```yaml
  serviceAccount:
    create: true
    annotations: {}
    name: ""
  ```

## 13.3 Resource requests/limits — never ship without them

A chart that renders a Deployment with no `resources:` block at all means
"no scheduling guarantees, no OOM protection, this Pod can consume the
entire node." Always default to *some* reasonable requests/limits, exposed
via `values.yaml` (the `toYaml` passthrough pattern from
[day1/05 §5.10](../day1/05-templating-deep-dive.md#510-toyaml--the-escape-hatch-for-pass-through-config)) so consumers can right-size per environment.

## 13.4 Pod security

```yaml
# values.yaml defaults worth shipping
podSecurityContext:
  runAsNonRoot: true
  runAsUser: 1000
  fsGroup: 1000

securityContext:
  allowPrivilegeEscalation: false
  readOnlyRootFilesystem: true
  capabilities:
    drop: ["ALL"]
```

Pass these through with `toYaml` the same way as `resources` — don't
hardcode them in the template, but **do** ship secure-by-default values so
a consumer has to deliberately opt out of hardening rather than opt in.

## 13.5 Image tags & pull policy

- Never default `image.tag` to `latest` in a chart meant for real
  environments (see [day1/06 §6.4](../day1/06-values-and-overrides.md#64-multi-environment-strategy-layered-values-files) and [12-cicd-gitops.md §12.6](12-cicd-gitops.md#126-choosing-image-tags-the-cicd--helm-handoff)) —
  default to `.Chart.AppVersion` instead, which at least ties the chart
  release to a specific, intentional app version.
- `imagePullPolicy: IfNotPresent` for pinned/immutable tags;
  `Always` only makes sense if you're (still) using floating tags, which
  you should be moving away from.

## 13.6 `NetworkPolicy` — don't assume flat cluster networking

Ship an optional `NetworkPolicy` (default `enabled: false` if your target
clusters can't be assumed to have a CNI that enforces them, otherwise
consider defaulting `true`) restricting ingress/egress to what the
application actually needs — especially for anything handling sensitive
data.

## 13.7 Avoid cluster-scoped resources in application charts

Resources like `ClusterRole`, `ClusterRoleBinding`, `CustomResourceDefinition`,
and `Namespace` itself affect the whole cluster, not just your release's
namespace. Bundling them into a regular application chart means:
- `helm uninstall` of *one team's* release can delete cluster-wide resources
  other teams silently depend on
- Installing the *same* chart twice (two releases) causes a naming
  collision on the cluster-scoped resource

Prefer: a separate, deliberately-cluster-scoped "platform" chart installed
exactly once, or CRDs placed in the special `crds/` directory (which Helm
treats specially — installed once, **never upgraded or deleted**
automatically by Helm, by design, precisely because CRD changes are
high-blast-radius).

## 13.8 Idempotency & drift

- Always use `helm upgrade --install` in automation (see
  [day1/03 §3.3](../day1/03-helm-basics.md#33-upgrading-a-release)), never a conditional
  "install if not exists, else upgrade" shell script — Helm already handles
  this correctly and atomically.
- If you're not using GitOps self-heal (see [12-cicd-gitops.md §12.3](12-cicd-gitops.md#123-gitops-argo-cd)), periodically
  diff live cluster state against what the chart+values would produce
  (`helm diff` plugin, or `kubectl diff` against `helm template` output) to
  catch manual `kubectl edit` drift before it causes a confusing incident.

## 13.9 Chart review checklist (use this on every PR)

- [ ] No secrets in `values.yaml` or template defaults
- [ ] Every optional resource gated by an `enabled` flag
- [ ] `resources`, `podSecurityContext`, `securityContext` all exposed and
      defaulted sensibly
- [ ] No `latest`/floating tags as the chart's own default
- [ ] `Chart.yaml: version` bumped correctly per [11-packaging-publishing.md §11.1](11-packaging-publishing.md#111-semantic-versioning-discipline-for-chartyaml-version)
- [ ] `helm lint --strict` and `helm unittest` both pass in CI (see [10-testing-linting.md](10-testing-linting.md))
- [ ] No cluster-scoped resources bundled into a namespace-scoped app chart
- [ ] README documents all values, prerequisites, and any breaking changes

**Day 2 core content complete.** Move on to the capstone work: [projects/](../projects/README.md).
