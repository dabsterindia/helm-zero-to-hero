# Lab 9 — Push and Pull a Chart via OCI

**Goal:** publish a chart to an OCI registry and install directly from it,
using the pattern from [09-repositories-oci.md](../../09-repositories-oci.md). No cloud account needed —
we spin up a throwaway local registry in Docker so this works entirely
offline.

**Time:** ~25 min

## Step 1 — Start a local OCI registry

```bash
docker run -d -p 5555:5000 --name helm-training-registry registry:2
curl -s http://localhost:5555/v2/_catalog     # should print {"repositories":[]}
```

This is a real, spec-compliant OCI registry (the same image Docker Hub's
own tooling is built on) — everything you do against it works identically
against ECR/GHCR/ACR/Harbor, just swap the hostname and add real auth.

> Local registries like this default to **plain HTTP**, not HTTPS. Every
> `helm` command against it below needs `--plain-http`. Against a real
> registry, drop that flag — you'd only ever need `--insecure` there, to
> skip *certificate validation* on an HTTPS endpoint with a self-signed cert
> (a different situation from no-TLS-at-all).

## Step 2 — Package a chart

Use any chart you've already built this course — e.g. Day 1's Lab 4 chart:

```bash
helm package ../../../day1/labs/lab04-build-custom-chart/solution/mychart -d /tmp/dist
ls /tmp/dist
```

## Step 3 — Push it

```bash
helm push /tmp/dist/mychart-0.1.0.tgz oci://localhost:5555/charts --plain-http
```

Confirm the registry now has it:

```bash
curl -s http://localhost:5555/v2/charts/mychart/tags/list
```

## Step 4 — Pull it back down

```bash
mkdir -p /tmp/pulled   # helm pull does NOT create -d's target directory for you — make it first
helm pull oci://localhost:5555/charts/mychart --version 0.1.0 --plain-http -d /tmp/pulled
ls /tmp/pulled
```

## Step 5 — Inspect and render straight from the registry (no local pull needed)

```bash
helm show values oci://localhost:5555/charts/mychart --version 0.1.0 --plain-http
helm template demo oci://localhost:5555/charts/mychart --version 0.1.0 --plain-http | head -20
```

Notice there's no `helm repo add` step anywhere — that's the core
difference from classic repos covered in [09-repositories-oci.md §9.1](../../09-repositories-oci.md#91-two-ways-to-distribute-charts).

## Step 6 — Install directly from the registry

```bash
helm install demo oci://localhost:5555/charts/mychart --version 0.1.0 --plain-http \
  --namespace oci-demo --create-namespace
kubectl get all -n oci-demo
helm uninstall demo -n oci-demo && kubectl delete ns oci-demo
```

## Step 7 — Push a second version and confirm both are retrievable

```bash
# bump the version, repackage, push again
helm package ../../../day1/labs/lab04-build-custom-chart/solution/mychart \
  --version 0.2.0 -d /tmp/dist
helm push /tmp/dist/mychart-0.2.0.tgz oci://localhost:5555/charts --plain-http

curl -s http://localhost:5555/v2/charts/mychart/tags/list
# should now list both "0.1.0" and "0.2.0"

helm pull oci://localhost:5555/charts/mychart --version 0.1.0 --plain-http -d /tmp/pulled
helm pull oci://localhost:5555/charts/mychart --version 0.2.0 --plain-http -d /tmp/pulled
```

## Cleanup

```bash
docker rm -f helm-training-registry
rm -rf /tmp/dist /tmp/pulled
```

## Discussion

1. Unlike a classic repo, there's no `index.yaml` and no `helm search` —
   how would a teammate discover which chart versions exist in an OCI
   registry? (Hint: look at what you used in Step 3/Step 7's `curl` calls,
   and separately, what a registry's own web UI — ECR console, GHCR
   package page, Harbor UI — gives you.)
2. In a real pipeline, where would `helm registry login` credentials come
   from, and why is that safer than a chart repo with no auth at all?

## Success criteria

- [ ] Pushed a chart to a local OCI registry and confirmed it's listed via the registry API
- [ ] Pulled it back down and diffed it against the original packaged `.tgz`
- [ ] Rendered and installed directly from the `oci://` reference, no local pull required
- [ ] Pushed a second version and confirmed both versions coexist in the registry

**Next:** [10-testing-linting.md](../../10-testing-linting.md), then [Lab 10](../lab10-testing-linting/README.md)
