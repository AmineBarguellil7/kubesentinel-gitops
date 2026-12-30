# kubesentinel-gitops

**The recipe book of the KubeSentinel cluster: what is in `main` is what runs.**

[Argo CD](https://argo-cd.readthedocs.io/) watches this repo and keeps the cluster identical to it. Every Application syncs automatically with `prune` and `selfHeal`, so a change made by hand in the cluster is reverted.

The agent code, Terraform (kind + Argo CD) and the full documentation with the demo video are in [kubesentinel](https://github.com/AmineBarguellil7/kubesentinel).

## Who can change this repo

- **A human** edits a manifest and pushes to `main`. That's also how the demo breaks things on purpose, for example by setting the `payments` memory to `20Mi`.
- **The KubeSentinel agent** can only **propose** a change. It pushes a small fix to a `fix/<alert>-<incident>` branch and opens a pull request. `main` changes only when a human clicks **Approve and merge** in Slack. The agent never pushes to `main` and has read-only access to the cluster.

Real examples of fixes the agent proposed and a human approved:

| PR | Problem | Fix |
|---|---|---|
| [#1](https://github.com/AmineBarguellil7/kubesentinel-gitops/pull/1) | `payments` OOMKilled (memory limit `20Mi`) | limit → `128Mi` |
| [#2](https://github.com/AmineBarguellil7/kubesentinel-gitops/pull/2) | `payments` image tag that doesn't exist | image → `:dev` |
| [#3](https://github.com/AmineBarguellil7/kubesentinel-gitops/pull/3) | `payments` OOMKilled (the demo video) | limit → `128Mi` |

## What the agent is allowed to change

The agent's safety review only accepts small changes to **Deployments in `apps/demo/`**:

- replicas (1–5)
- image tag
- CPU and memory requests and limits
- env values
- probe paths and ports

Anything else (RBAC, Secrets, the agent itself, the monitoring stack) can only be changed by a human.

## Layout

```
bootstrap/root-app.yaml    the "app of apps": applied once by Terraform, it creates every Application in apps/
apps/
  demo-app.yaml, demo/     the demo shop (api, orders, payments, redis), ServiceMonitor and alert rules
  monitoring-app.yaml      Prometheus and Alertmanager (kube-prometheus-stack)
  metrics-server-app.yaml  metrics-server, for kubectl top
  agent-app.yaml, agent/   the KubeSentinel agent: Deployment, read-only RBAC, volume, Service
tests/                     promtool tests for the demo alerts (tests/run.sh, needs Docker)
```

## Making a change

Edit a manifest, commit and push to `main`. Argo CD checks the repo about every 3 minutes. To sync right away:

```bash
kubectl -n argocd annotate application demo argocd.argoproj.io/refresh=normal --overwrite
```

If a commit can't be applied, the `demo` app retries 5 times with a growing wait, always using the latest commit. So pushing a fix is enough; nothing needs to be unblocked by hand.

## Secrets

No keys or tokens are stored here. The agent's Secret is created outside Git by `make agent-secrets` in the [kubesentinel](https://github.com/AmineBarguellil7/kubesentinel) repo.
