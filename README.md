# kubesentinel-gitops

The desired state of the `kubesentinel` cluster. Argo CD syncs this repo, and it is the only source of truth: what is in `main` is what runs. All Applications sync automatically with `prune` and `selfHeal`, so manual changes in the cluster are reverted.

It is also **the only repo the KubeSentinel agent may change**, and only through pull requests. The agent pushes a one-line fix to a `fix/<alert>-<incident>` branch and opens a PR. `main` changes only when a human approves the merge in Slack. The agent never pushes to `main` and has read-only access to the cluster.

Agent code, Terraform (kind + Argo CD) and the full documentation are in [kubesentinel](https://github.com/AmineBarguellil7/kubesentinel).

## Layout

```
bootstrap/root-app.yaml    App of apps, applied once by Terraform; creates every Application in apps/
apps/
  demo-app.yaml, demo/     Demo shop (api, orders, payments, redis), ServiceMonitor, alert rules, dashboard
  monitoring-app.yaml      kube-prometheus-stack: Prometheus, Alertmanager (Grafana off)
  metrics-server-app.yaml  metrics-server, for kubectl top
  agent-app.yaml, agent/   KubeSentinel agent: Deployment, read-only RBAC, PVC, Service
tests/                     promtool tests for the demo alerts (tests/run.sh, needs Docker)
```

The agent's reviewer accepts changes only to Deployments under `apps/demo/`: replicas, image tag, CPU/memory requests and limits, env values and probe paths/ports.

## Making a change

Edit a manifest, commit, push to `main`. Argo CD polls about every 3 minutes; to sync now:

```bash
kubectl -n argocd annotate application demo argocd.argoproj.io/refresh=normal --overwrite
```

If a commit can't be applied, the `demo` app retries 5 times with backoff, and each retry uses the latest commit, so pushing a fix is enough.

No secrets are stored here. The agent's Secret is created outside Git by `make agent-secrets` in the kubesentinel repo.
