### Q7 — 6 points · Fix NetworkPolicy traffic by relabelling pods

Namespace `q7` has three pods, `frontend`, `backend` and `database`, and three NetworkPolicies:
`deny-all`, `allow-frontend-to-backend` and `allow-backend-to-db`.

Traffic `frontend → backend → database` is blocked because the pods carry the wrong labels.

Fix it by changing **only the pod labels**. Do not edit, delete or create NetworkPolicies. Read the
policies to find the labels they expect.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
