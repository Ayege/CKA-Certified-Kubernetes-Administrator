## 04 — RBAC

Role-Based Access Control decides who can do what in the cluster. A **Role** lists permissions
(verbs on resources) inside one namespace; a **ClusterRole** does the same cluster-wide or for
cluster-scoped resources such as nodes. A **RoleBinding** or **ClusterRoleBinding** grants those
permissions to a user, group or ServiceAccount. RBAC is additive: there are no "deny" rules, so
anything not granted is forbidden.

Three details sink people on the exam:

1. **The core API group is `""`**, not `"v1"`. Pods, services, configmaps and secrets live there.
2. **The `--as` format is strict**: `system:serviceaccount:<namespace>:<name>`. Get it wrong and
   `kubectl auth can-i` quietly answers `no`.
3. **Subresources need their own rule.** `kubectl scale` uses `deployments/scale`, which a rule for
   `deployments` alone does not cover.

**What you will do**

1. Create a ServiceAccount, a namespaced Role and a RoleBinding.
2. Grant read access to nodes with a ClusterRole and ClusterRoleBinding.
3. Allow scaling deployments through the `deployments/scale` subresource, without granting delete.

The terminal waits until setup finishes. Namespace `exercise-04` is pre-created.
