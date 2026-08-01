# Further Reading & Reference

## Official documentation

- [helm.sh/docs](https://helm.sh/docs/) — the canonical reference; the
  ["Best Practices" section](https://helm.sh/docs/chart_best_practices/) is
  worth reading end to end after finishing this course
- [Chart Template Guide](https://helm.sh/docs/chart_template_guide/) —
  deeper dive on everything in [day1/05](../day1/05-templating-deep-dive.md)
- [Sprig function documentation](https://masterminds.github.io/sprig/) —
  every string/list/dict/date/crypto function available in templates
- [Helm CLI reference](https://helm.sh/docs/helm/helm/) — every command and flag

## Discovery

- [Artifact Hub](https://artifacthub.io) — search public charts across
  every repo type (see [day2/09 §9.5](../day2/09-repositories-oci.md#95-artifact-hub--discovery-across-the-whole-ecosystem))
- [Bitnami chart catalog](https://github.com/bitnami/charts) — the most
  widely used production-grade chart set; excellent charts to *read* even
  if you don't deploy them, for real-world templating patterns

## Tooling referenced in this course

| Tool | Purpose | Where used |
|---|---|---|
| [kubeconform](https://github.com/yannh/kubeconform) | Schema-validate rendered manifests against the real Kubernetes OpenAPI spec | [day2/10](../day2/10-testing-linting.md) |
| [helm-unittest](https://github.com/helm-unittest/helm-unittest) | Unit test template logic without a cluster | [day2/10](../day2/10-testing-linting.md), Projects 1 & 4 |
| [helmfile](https://github.com/helmfile/helmfile) | Declaratively manage many releases/environments | [Project 2](../projects/project02-multienv-helmfile/README.md) |
| [helm-docs](https://github.com/norwoodj/helm-docs) | Auto-generate a values-table README from `values.yaml` comments | [day2/11 §11.7](../day2/11-packaging-publishing.md#117-readme-conventions-consumers-actually-rely-on) |
| [ChartMuseum](https://chartmuseum.com/) | Self-hosted classic chart repository with an upload API | [day2/09 §9.2](../day2/09-repositories-oci.md#92-classic-repo-how-indexyaml-works) |
| [Argo CD](https://argo-cd.readthedocs.io/) | GitOps controller, native Helm chart support | [day2/12](../day2/12-cicd-gitops.md), [Project 3](../projects/project03-cicd-gitops/README.md) |
| [Flux](https://fluxcd.io/) | GitOps controller, `HelmRelease` CRD | [day2/12](../day2/12-cicd-gitops.md), [Project 3](../projects/project03-cicd-gitops/README.md) |
| [External Secrets Operator](https://external-secrets.io/) | Sync secrets from a cloud secret manager into Kubernetes Secrets | [day2/13 §13.1](../day2/13-best-practices-security.md#131-secrets-never-in-valuesyaml) |
| [Sealed Secrets](https://github.com/bitnami-labs/sealed-secrets) | Git-safe encrypted Secrets | [day2/13 §13.1](../day2/13-best-practices-security.md#131-secrets-never-in-valuesyaml) |
| [helm-secrets](https://github.com/jkroepke/helm-secrets) (SOPS-based) | Encrypt values files themselves | [day2/13 §13.1](../day2/13-best-practices-security.md#131-secrets-never-in-valuesyaml) |
| [kind](https://kind.sigs.k8s.io/) / [minikube](https://minikube.sigs.k8s.io/) / [k3d](https://k3d.io/) | Local Kubernetes clusters for every lab in this course | throughout |

## Where to go after this course

- **Kustomize** — if your org already has heavy investment there, learn how
  it composes with Helm ([day1/01 §1.3](../day1/01-introduction-to-helm.md#13-helm-vs-alternatives), [day2/12 §12.5](../day2/12-cicd-gitops.md#125-where-kustomize-fits-in-either-model))
  rather than treating it as a competitor to replace Helm with.
- **Operators / Operator SDK** — for applications needing logic beyond
  what a template + values can express (custom reconciliation, complex
  day-2 operations) — a different tool for a different problem than Helm
  solves.
- **cdk8s / Pulumi Kubernetes provider** — "real programming language
  instead of a templating language" alternatives, worth knowing exist even
  if you don't adopt them.
- **CNCF Helm Slack** (#helm-users on the CNCF Slack) — active community,
  good place for real-world "is this a bug or am I holding it wrong"
  questions once you're past the basics covered here.

## A note on staying current

This course was built and verified against both Helm 3.15.x and Helm 4.2.x
(see the callout in [day1/01 §1.4](../day1/01-introduction-to-helm.md#14-helm-2-vs-helm-3-know-this-it-comes-up-constantly)). Whatever version ships next, the
fundamentals — charts, releases, templates, values, hooks — have proven
stable across major version boundaries so far; expect small CLI flag
changes (as happened with `--atomic`/`--rollback-on-failure` and
`--dry-run`), not architectural rewrites. Always cross-check `helm version`
against `helm <command> --help` when something in a blog post or even this
course doesn't match what you see.
