### Q13 — 5 points · Create a NodePort Service

In namespace `q13`, Deployment `api-server` runs pods labelled `app=api` that listen on port `9090`.

Create a Service `api-nodeport` in namespace `q13` that:

- is type `NodePort`
- selects pods labelled `app=api`
- exposes port `80`, forwarding to target port `9090`

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
