### Q6 — 8 points · Canary deployment with a manual traffic split

In namespace `q6`, Deployment `web-app` runs 5 replicas with pod labels `app=webapp, version=v1`.
Service `web-service` selects `app=webapp`.

Split traffic 80/20 between the current version and a canary, by replica count:

1. Scale `web-app` to `8` replicas
2. Create Deployment `web-app-canary` with `2` replicas of `nginx:1.27-alpine`, pod labels
   `app=webapp, version=v2`
3. `web-service` must send traffic to all 10 pods. Don't change the Service.
4. Each Deployment's selector must match only its own pods

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
