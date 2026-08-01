# Lab 1 — Install & Verify Your Helm Environment

**Goal:** confirm `helm`, `kubectl`, and a local cluster are all working
together before we touch a single chart.

**Time:** ~15 min

## Steps

1. Install Helm 3 for your OS — see [02-installation-setup.md](../../02-installation-setup.md#21-installing-helm).

2. Verify the version (must be v3.x):
   ```bash
   helm version --short
   ```

3. Stand up a local cluster if you don't already have one:
   ```bash
   kind create cluster --name helm-training
   # or: minikube start   /   k3d cluster create helm-training
   ```

4. Confirm `kubectl` and `helm` agree on which cluster is "current":
   ```bash
   kubectl config current-context
   kubectl get nodes
   helm list --all-namespaces
   ```
   `helm list` should print `No resources found` — that's correct, you
   haven't installed anything yet.

5. Enable shell completion for your shell (bash or zsh) — see
   [02-installation-setup.md §2.3](../../02-installation-setup.md#23-shell-autocompletion-do-this-now-saves-you-all-week).

6. Add the two repos we'll use throughout Day 1:
   ```bash
   helm repo add bitnami https://charts.bitnami.com/bitnami
   helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
   helm repo update
   helm repo list
   ```

7. Sanity-check search works:
   ```bash
   helm search repo nginx
   ```

## Success criteria

- [ ] `helm version --short` prints a v3.x version
- [ ] `kubectl get nodes` shows at least one `Ready` node
- [ ] `helm list --all-namespaces` runs without error
- [ ] `helm repo list` shows `bitnami` and `ingress-nginx`
- [ ] `helm search repo nginx` returns at least one result

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| `Error: Kubernetes cluster unreachable` | `kubectl config current-context` points at nothing running — start/select your cluster |
| `helm: command not found` | Install didn't put the binary on `PATH` — check with `which helm` |
| `helm repo update` hangs | Corporate proxy/VPN blocking outbound HTTPS — check `https_proxy` env var |

**Next:** [Lab 2 — Your First Release](../lab02-first-release/README.md)
