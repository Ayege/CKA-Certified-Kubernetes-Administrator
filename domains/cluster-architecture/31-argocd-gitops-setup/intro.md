## 31 — Argo CD GitOps Setup

GitOps turns the usual deployment model around. Instead of you pushing manifests at a cluster with
`kubectl apply`, a controller **inside** the cluster pulls them from Git and keeps reconciling the
live state to match. A deploy becomes a git commit, and manual drift gets reverted automatically.

Argo CD's core object is the **Application**: a custom resource naming a source (repo, path,
revision) and a destination (cluster, namespace), plus a sync policy. Everything else is machinery.
Installing it is also good practice for two exam skills: applying a very large upstream manifest,
and waiting for a multi-component control plane to become ready.

**What you will do**

1. Create namespace `argocd` and install Argo CD into it.
2. Write and apply an `Application` that deploys the guestbook example with automated sync.

The terminal waits until setup has finished (setup only prepares the shell; Argo CD is not
pre-installed). This scenario needs outbound internet for the install manifest, the images, and the
example Git repo.

The install manifest is large. Apply it with `--server-side`, or you will hit the
`metadata.annotations: Too long` error, which is the most common Argo CD install failure.
