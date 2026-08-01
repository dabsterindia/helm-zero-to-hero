# 2. Installation & Setup

## 2.1 Installing Helm

Pick your platform:

```bash
# macOS (Homebrew)
brew install helm

# Linux (script installer — works almost anywhere)
curl -fsSL -o get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3
chmod 700 get_helm.sh
./get_helm.sh

# Windows (Chocolatey)
choco install kubernetes-helm

# Or grab a binary directly from the releases page and put it on PATH
# https://github.com/helm/helm/releases
```

Verify:

```bash
helm version
# version.BuildInfo{Version:"v3.15.x", ...}   <- Helm 3, or
# version.BuildInfo{Version:"v4.2.x", ...}    <- Helm 4
```

Either major version is fine for this course — see the callout in
[01-introduction-to-helm.md §1.4](01-introduction-to-helm.md#14-helm-2-vs-helm-3-know-this-it-comes-up-constantly) if you're on v4 and want to know what's different.

There is no server-side install step — no Tiller (see [01](01-introduction-to-helm.md#14-helm-2-vs-helm-3-know-this-it-comes-up-constantly)).
Helm reads your existing kubeconfig (`~/.kube/config` / `$KUBECONFIG`) and
talks to whatever cluster/context `kubectl` is currently pointed at.

```bash
kubectl config current-context   # this is the cluster helm will target
```

## 2.2 A local cluster to practice against

Any of these work for the whole course. Pick one:

```bash
# kind (Kubernetes in Docker) — recommended, fast, disposable
kind create cluster --name helm-training

# minikube
minikube start

# k3d
k3d cluster create helm-training

# Or use Docker Desktop's built-in single-node Kubernetes
```

Confirm `kubectl` and `helm` are pointed at it:

```bash
kubectl get nodes
helm list --all-namespaces   # should return "No resources found" — that's expected
```

## 2.3 Shell autocompletion (do this now, saves you all week)

```bash
# bash
helm completion bash > /usr/local/etc/bash_completion.d/helm   # or per your shell's completion dir

# zsh
echo 'source <(helm completion zsh)' >> ~/.zshrc

# check it works
helm ins<TAB>   # should complete to "helm install"
```

## 2.4 Adding your first chart repositories

Helm 3 ships with **zero** default repositories (unlike Helm 2's `stable`).
You add the ones you need:

```bash
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx

helm repo list
helm repo update      # refresh the local index cache (~/.cache/helm)
```

`helm search` works against the local index of added repos, and against
Artifact Hub without adding anything first:

```bash
helm search repo nginx           # search within added repos
helm search hub wordpress        # search all of Artifact Hub (hub.helm.sh)
```

## 2.5 Where Helm keeps its state

Useful to know when debugging "why isn't Helm picking up my config" — exact
defaults vary by OS and Helm major version, so always check `helm env`
rather than trusting a table from a blog post:

| Purpose | Linux default | macOS default (Helm 4) |
|---|---|---|
| Config (repositories.yaml, registry auth) | `~/.config/helm/` | `~/Library/Preferences/helm/` |
| Cache (repo indexes, downloaded charts) | `~/.cache/helm/` | `~/Library/Caches/helm/` |
| Data (plugin installs) | `~/.local/share/helm/` | `~/Library/helm/` |
| *(in-cluster)* Release history | Secrets in each release's namespace — **not** a local file | (same) |

Helm 3 on macOS historically defaulted to the Linux-style `~/.cache/helm` /
`~/.config/helm` paths; Helm 4 switched macOS to OS-native locations. Either
way:

```bash
helm env    # prints all of these paths resolved for YOUR machine/version — trust this over any table
```

## 2.6 Editor tooling (recommended, not required)

- VS Code: **"Kubernetes"** extension (Microsoft) adds Helm chart
  IntelliSense/linting; there's also a dedicated **"Helm Intellisense"** extension.
- `helm lint` and `helm template` (covered later) are your real safety net —
  editor tooling is a convenience, not a substitute.

---
**Lab time:** [Lab 1 — Install & Verify Your Helm Environment](labs/lab01-installation/README.md)

**Next:** [03-helm-basics.md](03-helm-basics.md)
