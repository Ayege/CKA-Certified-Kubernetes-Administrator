### Q16 — 7 points · Requests and limits under a ResourceQuota

Namespace `q16` has a ResourceQuota.

1. Read the quota's limits
2. Create Pod `resource-pod` in namespace `q16`, image `nginx:latest`, with:
   - CPU and memory **limits** set to exactly **half** of the quota's `limits.cpu` and
     `limits.memory`
   - **requests** of at least `100m` CPU and `128Mi` memory
3. The pod must be `Running`

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
