# GitOps Pipeline with ArgoCD

> **#100DaysOfDevOps — Day 1**
> A production-style GitOps pipeline: push code → GitHub Actions builds and pushes a Docker image → ArgoCD detects the manifest change and syncs the cluster. Automatically.

![CI](https://github.com/YOUR_GITHUB_USERNAME/gitops-argocd-pipeline/actions/workflows/ci.yml/badge.svg)

---

## What this project does

Every time you push to `main`, this happens automatically:

```
Git push → GitHub Actions CI
               │
               ├─ Builds Docker image
               ├─ Pushes to GitHub Container Registry (ghcr.io)
               └─ Updates image tag in k8s/deployment.yaml
                               │
                               └─ ArgoCD detects the change
                                       │
                                       └─ Syncs cluster to match Git ✓
```

No manual `kubectl apply`. No SSH-ing into servers. Git is the single source of truth.

---

## Stack

| Layer | Tool |
|---|---|
| App | Python / Flask |
| Container | Docker (multi-stage build) |
| CI | GitHub Actions |
| Registry | GitHub Container Registry (ghcr.io) |
| Cluster | k3d (k3s in Docker — runs locally) |
| GitOps | ArgoCD |
| Ingress | nginx ingress controller |

---

## Project structure

```
gitops-argocd-pipeline/
├── .github/
│   └── workflows/
│       └── ci.yml              # Build, push, update manifest
├── app/
│   ├── main.py                 # Flask app
│   ├── requirements.txt
│   └── Dockerfile              # Multi-stage build
├── k8s/
│   ├── namespace.yaml
│   ├── deployment.yaml         # ← CI updates the image tag here
│   ├── service.yaml
│   └── ingress.yaml
├── argocd/
│   └── application.yaml        # Tells ArgoCD what to watch
└── scripts/
    └── setup.sh                # One-command local bootstrap
```

---

## Getting started

### Prerequisites

- Docker Desktop or Rancher Desktop running
- `kubectl` installed ([install guide](https://kubernetes.io/docs/tasks/tools/))
- `curl` installed

### 1. Clone and configure

```bash
git clone https://github.com/YOUR_GITHUB_USERNAME/gitops-argocd-pipeline
cd gitops-argocd-pipeline

# Replace YOUR_GITHUB_USERNAME in argocd/application.yaml and k8s/deployment.yaml
grep -r "YOUR_GITHUB_USERNAME" .
```

### 2. Bootstrap the local cluster

```bash
chmod +x scripts/setup.sh
./scripts/setup.sh
```

This installs k3d, creates a local Kubernetes cluster, installs nginx ingress, and installs ArgoCD. Takes about 2 minutes.

### 3. Register the app with ArgoCD

```bash
kubectl apply -f argocd/application.yaml -n argocd
```

ArgoCD will now watch the `k8s/` folder in your repo and sync the cluster on every change.

### 4. Trigger the pipeline

Push any change to `app/main.py`:

```bash
echo "# updated" >> app/main.py
git add . && git commit -m "feat: trigger pipeline" && git push
```

Watch the GitHub Actions tab — then watch ArgoCD sync at `https://localhost:8888`.

---

## How the GitOps loop works

1. You push code to `main`
2. GitHub Actions builds the Docker image and tags it with the short commit SHA (e.g. `sha-abc1234`)
3. CI updates the `image:` line in `k8s/deployment.yaml` and pushes that commit back to `main`
4. ArgoCD detects the manifest change (it polls every 3 minutes, or you can use a webhook)
5. ArgoCD applies the updated manifest to the cluster — rolling update, zero downtime

The key insight: **you never run `kubectl apply` manually.** The cluster always reflects what's in Git.

---

## Concepts you'll learn building this

- **GitOps**: using Git as the single source of truth for cluster state
- **CI/CD pipelines**: automating build → test → push on every commit
- **Docker multi-stage builds**: keeping production images small and secure
- **Kubernetes basics**: Deployments, Services, Ingress, namespaces
- **Rolling deployments**: zero-downtime updates with readiness probes
- **Health checks**: liveness and readiness probes
- **Resource limits**: preventing runaway pods

---

## What's next (Days 2–7)

- [ ] Add Helm chart for the Kubernetes manifests
- [ ] Add Slack notification on successful deploy
- [ ] Set up staging → production promotion with manual approval gate
- [ ] Add Trivy container scanning to the CI pipeline
- [ ] Set up Prometheus + Grafana monitoring

---

## Author

Built as part of [#100DaysOfDevOps](https://www.linkedin.com/search/results/content/?keywords=%23100DaysOfDevOps) — follow along on LinkedIn.
