### Q2 — 7 points · Workloads & Scheduling

In namespace `ops`, create a Deployment `nightly` with 2 replicas of `busybox:1.36` running
`sleep 3600`, that:

- runs **only** on nodes labelled `workload=batch`
- tolerates the node taint `batch=true:NoSchedule`

Then label and taint `node01` so the deployment becomes available. `controlplane` must not run these
pods.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
