## 06 — Deployment Rollout & Rollback

A `web` deployment already exists in `exercise-06` on `nginx:1.25`.

The trap: `rollout status` blocks forever on a failed rollout, and candidates sit watching it. If it
has not converged in ~30 seconds, Ctrl-C and go look at the pods.
