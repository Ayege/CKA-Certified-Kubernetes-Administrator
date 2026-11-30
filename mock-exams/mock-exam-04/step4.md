### Q4 — 6 points · Workloads & Scheduling

The Deployment `wordpress` in namespace `relative-fawn` runs 3 replicas on `controlplane` (it has a
`nodeSelector`; leave that in place). Its pods have no resource requests or limits.

1. Scale the Deployment down to `0`
2. Give each pod a fair, equal share of what `controlplane` has **left** for it, meaning
   allocatable resources minus what other pods on the node already request. Keep some headroom so
   the node stays stable
3. Set CPU and memory **requests and limits**, and make the init container use exactly the same
   requests and limits as the main container
4. Scale back to `3` replicas. All 3 must be running

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
