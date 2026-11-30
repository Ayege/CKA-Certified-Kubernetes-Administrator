## 20 — Pod Security Standards

Pod Security Admission (PSA) enforces the **Pod Security Standards** and replaced PodSecurityPolicy.
It is configured entirely with **namespace labels**: there is no object to create, which is why
the question looks deceptively small.

```
pod-security.kubernetes.io/<MODE>: <LEVEL>
```

- MODE: `enforce` rejects the pod, `audit` records a violation in the API audit log, and `warn`
  sends a warning to the client (`kubectl`).
- LEVEL: `privileged` (no restrictions), `baseline` (blocks known privilege escalations such as
  `privileged: true` and host namespaces), `restricted` (hardened: non-root, seccomp, all
  capabilities dropped).

The distinction that gets tested: only `enforce` **blocks the pod**. `audit` and `warn` let it run.
You can set several modes on the same namespace, each with its own level.

### What you will do

1. Label three namespaces with different modes and levels.
2. Prove the difference: one privileged pod gets rejected, a compliant pod runs, and a privileged
   pod runs under audit-only.

The terminal waits until setup finishes. Namespaces `exercise-20`, `exercise-20-baseline` and
`exercise-20-audit` are pre-created **without** any Pod Security labels.
