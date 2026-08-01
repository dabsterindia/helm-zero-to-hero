# Lab 11 — Package, Publish (Classic Repo + OCI), and Version Correctly

**Goal:** package a chart, publish it both ways covered in
[09-repositories-oci.md](../../09-repositories-oci.md)/[11-packaging-publishing.md](../../11-packaging-publishing.md) — a classic static-file repo and an OCI
registry — and practice semver decision-making on realistic chart changes.

**Time:** ~30 min

We'll reuse Day 1 Lab 4's `mychart` as the chart to publish — you don't need
to write any new templates for this lab.

## Part A — Package

```bash
mkdir -p /tmp/dist
helm package ../../../day1/labs/lab04-build-custom-chart/solution/mychart -d /tmp/dist
ls /tmp/dist
```

## Part B — Publish to a classic HTTP repo (local, static-file-server based)

```bash
mkdir -p /tmp/classicrepo
cp /tmp/dist/mychart-0.1.0.tgz /tmp/classicrepo/
cd /tmp/classicrepo
helm repo index . --url http://localhost:8899
cat index.yaml     # inspect the generated index — this is the ENTIRE mechanism, no magic
```

Serve it (any static file server works — this is exactly what GitHub
Pages/S3/ChartMuseum do for you in production):

```bash
python3 -m http.server 8899 &
```

Consume it like any public chart repo:

```bash
helm repo add local-training-repo http://localhost:8899
helm repo update local-training-repo
helm search repo local-training-repo/mychart
helm install fromrepo local-training-repo/mychart --namespace pub-demo --create-namespace --dry-run=client
```

Cleanup: `kill %1` (stops the background http.server), `helm repo remove local-training-repo`.

## Part C — Publish to an OCI registry

Reuse the local registry pattern from [Lab 9](../lab09-oci-registry/README.md):

```bash
docker run -d -p 5555:5000 --name helm-training-registry registry:2
helm push /tmp/dist/mychart-0.1.0.tgz oci://localhost:5555/charts --plain-http
helm install fromoci oci://localhost:5555/charts/mychart --version 0.1.0 --plain-http \
  --namespace pub-demo --create-namespace --dry-run=client
```

Notice: no `index.yaml` generation step at all for OCI — the push itself
registers the version. Confirm you understand *why* that's possible for OCI
but not for the classic repo (hint: re-read [09-repositories-oci.md §9.1](../../09-repositories-oci.md#91-two-ways-to-distribute-charts)).

## Part D — Semver decision practice

For each scenario below, decide: **patch**, **minor**, or **major** bump
from `1.4.2`? Write your answer and one sentence of reasoning before
checking against [11-packaging-publishing.md §11.1](../../11-packaging-publishing.md#111-semantic-versioning-discipline-for-chartyaml-version).

1. You fixed a typo in a `NOTES.txt` help string.
2. You added a new optional `podDisruptionBudget.enabled` value (default
   `false`), with a new template gated on it.
3. You renamed `values.yaml`'s `service.httpPort` to `service.port` because
   the old name was confusing.
4. You changed `replicaCount`'s default from `1` to `3`.
5. You upgraded the bundled `postgresql` subchart dependency from `12.x.x`
   to `13.x.x` (a new major version of Postgres itself).

<details>
<summary>Check your answers</summary>

1. **Patch** — no behavior change, cosmetic only.
2. **Minor** — new capability, fully backward compatible (old values files
   still produce identical output since the default is `false`).
3. **Major** — anyone with `service.httpPort` set in their own values file
   silently stops taking effect. Breaking, even though nothing "crashes."
4. **Minor at least, arguably major** — a default value change alters
   behavior for anyone relying on the old default with no override. Many
   teams treat default-value changes conservatively as major; at minimum
   this needs a changelog callout either way, and is genuinely debatable
   between minor and major — the discussion is the point of this exercise.
5. **Major** — Postgres major version upgrades are NOT drop-in compatible
   (can require manual `pg_upgrade` steps); silently changing this out from
   under a consumer on a routine chart upgrade is exactly the kind of
   surprise semver exists to prevent.
</details>

## Cleanup

```bash
docker rm -f helm-training-registry
kubectl delete ns pub-demo 2>/dev/null
rm -rf /tmp/dist /tmp/classicrepo
```

## Success criteria

- [ ] Chart successfully published and installable via both a classic repo and OCI
- [ ] You can articulate why OCI needs no separate index step
- [ ] Your semver answers for Part D match the reasoning in [11-packaging-publishing.md §11.1](../../11-packaging-publishing.md#111-semantic-versioning-discipline-for-chartyaml-version) (some are
      deliberately debatable — the reasoning matters more than the exact label)

**Next:** [12-cicd-gitops.md](../../12-cicd-gitops.md), then [Lab 12](../lab12-cicd-pipeline/README.md)
