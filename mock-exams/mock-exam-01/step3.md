### Q3 — 9 points · Services & Networking

The `cache` pod in namespace `data` (service `cache:6379`) is reachable from anywhere. Lock it down.

Create a NetworkPolicy `cache-lockdown` in `data` so that:

- pods labelled `app=cache` accept ingress **only** from the `edge` namespace, **only** on TCP 6379
- no other pod in `data` is affected by this policy

Also ensure a `default-deny-ingress` policy exists in `data`, otherwise the lockdown is decorative.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
