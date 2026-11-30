### Q16 — 5 points · Workloads & Scheduling

The Deployment `resource-app` in namespace `patch-ns` has limits that are too low for its workload
(CPU `200m`, memory `256Mi`).

Using **only `kubectl patch`** (not `kubectl edit`, `kubectl apply` or `kubectl set`):

1. Set the CPU limit of the `nginx` container to `500m`
2. Set the memory limit of the `nginx` container to `512Mi`

Do not change the requests. The Deployment must stay available with 2 replicas.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
