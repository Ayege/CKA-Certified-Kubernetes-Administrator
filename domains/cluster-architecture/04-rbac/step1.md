## Task

A CI job runs as its own ServiceAccount. It must manage pods and read services in its namespace,
and nothing more.

Namespace `exercise-04` already exists. In it, create:

1. ServiceAccount `dev-sa`
2. Role `pod-manager` allowing:
   - `get`, `list`, `watch`, `create`, `delete` on **pods**
   - `get`, `list` on **services**
3. RoleBinding `dev-pod-access` that binds Role `pod-manager` to ServiceAccount `dev-sa`

Then confirm `dev-sa` can list pods in `exercise-04` but not in `default`.

<details><summary>What the checker verifies</summary>

- Namespace `exercise-04`, ServiceAccount `dev-sa`, Role `pod-manager` and RoleBinding
  `dev-pod-access` all exist
- `dev-sa` can `get`, `list`, `watch`, `create` and `delete` pods in `exercise-04`
- `dev-sa` can `list` services in `exercise-04`
- `dev-sa` **cannot** `delete` services (catches `verbs: ["*"]`)
- `dev-sa` **cannot** list pods in `default` (catches a ClusterRoleBinding instead of a RoleBinding)

</details>

<details><summary>Hint</summary>

All three objects have imperative commands: `k create sa`, `k create role --verb=... --resource=...`
and `k create rolebinding --role=... --serviceaccount=<ns>:<name>`. One `create role` command can
only give the same verbs to every resource, so services need a second rule (YAML, or `k edit`).
Docs: [Using RBAC Authorization: Role and ClusterRole](https://kubernetes.io/docs/reference/access-authn-authz/rbac/#role-and-clusterrole).

</details>

<details><summary>Solution</summary>

```plain
k create sa dev-sa -n exercise-04
cat <<'EOF' | k apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata: {name: pod-manager, namespace: exercise-04}
rules:
- apiGroups: [""]
  resources: ["pods"]
  verbs: ["get","list","watch","create","delete"]
- apiGroups: [""]
  resources: ["services"]
  verbs: ["get","list"]
EOF
k create rolebinding dev-pod-access -n exercise-04 --role=pod-manager --serviceaccount=exercise-04:dev-sa
```{{exec}}

**Why this works**

- `apiGroups: [""]` is the core group, where pods and services live.
- Two rules give pods and services different verb lists. Every rule is checked on its own and the
  permissions add up.
- A RoleBinding only grants permissions inside its own namespace, so `dev-sa` gets nothing in
  `default`.
- `--serviceaccount=exercise-04:dev-sa` takes `namespace:name`. It fills in the binding's `subjects`
  with `kind: ServiceAccount`.

**Common mistakes**

- `apiGroups: ["v1"]`: there is no group called `v1`, so the rule matches nothing and every check
  says `no`.
- `verbs: ["*"]` to save typing: the "cannot delete services" check fails.
- A ClusterRoleBinding to "make sure it works": `dev-sa` can now list pods everywhere, and the scope
  check fails.
- `--serviceaccount=dev-sa` without the namespace: the command errors out. It needs `ns:name`.

**Check it yourself**

```plain
k auth can-i list pods -n exercise-04 --as=system:serviceaccount:exercise-04:dev-sa
k auth can-i list pods -n default --as=system:serviceaccount:exercise-04:dev-sa
k auth can-i --list -n exercise-04 --as=system:serviceaccount:exercise-04:dev-sa
```{{exec}}

</details>
