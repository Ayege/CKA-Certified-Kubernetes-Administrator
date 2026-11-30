### Q1 — 8 points · Secret from hard-coded variables

Deployment `api-server` in namespace `q1` has database credentials hard-coded as environment
variables: `DB_USER=admin` and `DB_PASS=Secret123!`.

1. Create a Secret `db-credentials` in namespace `q1` holding these two values, with keys
   `DB_USER` and `DB_PASS`
2. Update Deployment `api-server` so both variables are read from the Secret with
   `valueFrom.secretKeyRef`, with no plain-text values left
3. Keep the Deployment's name and namespace, and make sure the rollout completes

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
