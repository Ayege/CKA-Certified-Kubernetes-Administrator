### Q4 — 5 points · Fix a pod with the wrong ServiceAccount

Pod `metrics-pod` in namespace `q4` runs as ServiceAccount `wrong-sa` and can't read the pods and
services it needs to monitor.

The namespace already has ServiceAccounts `monitor-sa`, `wrong-sa` and `admin-sa`; Roles
`metrics-reader`, `full-access` and `view-only`; and RoleBindings `monitor-binding` and
`admin-binding`.

1. Work out which existing ServiceAccount is bound to a Role that grants **exactly** what the pod
   needs (read pods and services), without over-granting
2. Make `metrics-pod` use that ServiceAccount. It must end up `Running`.
3. Don't create or change any Role or RoleBinding.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
