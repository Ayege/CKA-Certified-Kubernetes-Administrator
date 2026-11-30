### Q10 — 7 points · Add a readiness probe

Deployment `api-deploy` in namespace `q10` serves HTTP on port `8080`.

Add a readiness probe to its container:

- HTTP GET on path `/ready`, port `8080`
- `initialDelaySeconds: 5`
- `periodSeconds: 10`

The rollout must complete with every pod `Ready`.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
