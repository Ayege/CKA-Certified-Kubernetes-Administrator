### Q9 — 5 points · Workloads & Scheduling

1. Taint `node01` so that normal pods cannot be scheduled on it:
   key `PERMISSION`, value `granted`, effect `NoSchedule`
2. Create a pod `permission-pod` in namespace `default` (image `nginx:1.27-alpine`) that runs **on
   `node01`**. Give it the toleration it needs to be allowed there

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
