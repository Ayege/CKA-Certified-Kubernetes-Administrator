## 13 — Helm Install & Upgrade

Helm is a package manager for Kubernetes. A **chart** is a packaged set of templated manifests, and
a **release** is one installed copy of a chart, with its own name, namespace and revision history.
The CKA tests Helm only at operator depth: add a repo, install with values, upgrade, read the
history, roll back. You will not be asked to write a chart.

The one idea to take away is that **Helm revisions are not Deployment revisions.** `helm rollback`
and `kubectl rollout undo` keep separate counters and can disagree. Always use the tool that made
the change to undo it.

**What you will do**

1. Install the `bitnami/nginx` chart as release `web` with 2 replicas, then upgrade it to 3
2. Roll the release back to revision 1 and confirm it is back at 2 replicas

The terminal waits until setup has finished. Setup installs `helm`, adds the `bitnami` repo and
creates namespace `exercise-13`. This scenario needs outbound internet to pull the chart and images.
