### Q2 — 8 points · Workloads & Scheduling

A deployment `api` exists in namespace `apps` on `nginx:1.25` with 4 replicas.

1. Change its strategy so that during an update **no more than 1 pod is unavailable** and **no more
   than 1 extra pod** is created
2. Roll it to `nginx:1.27`
3. Then roll it to `nginx:1.28`
4. Finally roll it **back to the revision running `nginx:1.27`** — not the previous one by luck, the
   correct one by revision number
5. All 4 replicas must be available at the end

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
