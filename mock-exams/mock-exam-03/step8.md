### Q8 — 6 points · Fix a broken Deployment manifest

`/root/broken-deploy.yaml` holds a Deployment for namespace `q8` that won't apply.

1. Fix the file **in place**: it must use `apiVersion: apps/v1` and have a `selector` that matches
   the pod template labels
2. Apply it, so Deployment `broken-deploy` runs `2` available replicas

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
