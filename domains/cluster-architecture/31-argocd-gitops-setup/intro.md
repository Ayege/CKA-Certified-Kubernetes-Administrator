## 31 — Argo CD GitOps Setup

GitOps inverts the deployment model: instead of pushing manifests at a cluster, a controller inside
the cluster pulls from Git and reconciles continuously. `kubectl apply` becomes a git commit.

Argo CD's core object is the **Application** — a CRD naming a source (repo, path, revision) and a
destination (cluster, namespace). Everything else is machinery.

The install manifest is large. Apply it with `--server-side` or you will hit the
`metadata.annotations: Too long` error, which is the single most common Argo CD install failure.
