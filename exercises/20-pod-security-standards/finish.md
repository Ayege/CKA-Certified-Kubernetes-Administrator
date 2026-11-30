## Done

Takeaways:

- Pod Security is configured with **namespace labels**: `pod-security.kubernetes.io/<mode>=<level>`.
- Only `enforce` blocks pods. `audit` writes to the audit log, and `warn` prints a warning in
  `kubectl`. Both still admit the pod.
- Labels apply at **admission** time. Labelling a namespace does not evict pods already running in it.
- To satisfy `restricted`, a pod needs `allowPrivilegeEscalation: false`, `runAsNonRoot: true`,
  `capabilities.drop: ["ALL"]` and `seccompProfile.type: RuntimeDefault`. The rejection message
  lists whichever of these are missing.
- `warn` is the safe way to roll out a stricter level: you see what would break before anything does.

Fastest exam commands:

```plain
k label ns NS pod-security.kubernetes.io/enforce=restricted --overwrite
k label --dry-run=server --overwrite ns NS pod-security.kubernetes.io/enforce=restricted   # preview which running pods would violate
```{{copy}}

### Docs

- [Pod Security Standards](https://kubernetes.io/docs/concepts/security/pod-security-standards/)
- [Pod Security Admission](https://kubernetes.io/docs/concepts/security/pod-security-admission/)
- [Enforce Pod Security Standards with Namespace Labels](https://kubernetes.io/docs/tasks/configure-pod-container/enforce-standards-namespace-labels/)
- [Configure a Security Context for a Pod or Container](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/)
