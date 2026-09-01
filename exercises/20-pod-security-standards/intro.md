## 20 — Pod Security Standards

PSS replaced PodSecurityPolicy. It is entirely **namespace labels** — there is no separate object to
create, which is why the question looks deceptively small.

Label format:

```
pod-security.kubernetes.io/<MODE>: <LEVEL>
```

- MODE: `enforce` (reject), `audit` (log to the audit trail), `warn` (message to the client)
- LEVEL: `privileged` (no restrictions), `baseline` (blocks known escalations), `restricted`
  (hardened — non-root, seccomp, dropped capabilities)

The distinction that gets tested: `enforce` **blocks the pod**. `audit` and `warn` let it run.
