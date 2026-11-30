### Q11 — 6 points · Services & Networking

The Deployment `echo` runs in namespace `echo-sound` and listens on port 8080.

1. Expose it with a Service `echo-service`: type `NodePort`, service port `8080`
2. Create an Ingress `echo` in namespace `echo-sound` that serves `http://example.org/echo` from
   that Service
3. This must work:

```plain
curl NODEIP:NODEPORT/echo
```

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
