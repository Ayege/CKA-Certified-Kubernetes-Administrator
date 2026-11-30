### Q1 — 7 points · Workloads & Scheduling

In namespace `apps`:

1. ConfigMap `svc-config` with `TIMEOUT=30` and `RETRIES=5`
2. Secret `svc-token` with `API_KEY=abc123xyz`
3. Deployment `worker` — 2 replicas of `busybox:1.36` running `sleep 3600`, where each pod:
   - has `TIMEOUT` and `RETRIES` as env vars from the ConfigMap
   - has `API_KEY` as an env var from the Secret
   - mounts the whole ConfigMap as files at `/etc/svc`

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
