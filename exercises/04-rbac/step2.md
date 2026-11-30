## Task

The same CI job now needs to see which nodes exist. Nodes are **cluster-scoped**: they do not belong
to any namespace, so a Role cannot grant access to them.

1. Create ClusterRole `node-viewer` allowing `get` and `list` on **nodes**
2. Create ClusterRoleBinding `dev-node-access` binding `node-viewer` to ServiceAccount `dev-sa` in
   namespace `exercise-04`

<details><summary>What the checker verifies</summary>

- ClusterRole `node-viewer` exists
- ClusterRoleBinding `dev-node-access` exists
- `dev-sa` can `list` nodes
- `dev-sa` **cannot** `delete` nodes (over-grant check)

</details>

<details><summary>Hint</summary>

The commands mirror step 1: `k create clusterrole` and `k create clusterrolebinding`. ClusterRoles
and ClusterRoleBindings take no `-n`, but the ServiceAccount reference still needs its namespace.
Docs: [Using RBAC Authorization: ClusterRoleBinding example](https://kubernetes.io/docs/reference/access-authn-authz/rbac/#clusterrolebinding-example).

</details>

<details><summary>Solution</summary>

```plain
k create clusterrole node-viewer --verb=get,list --resource=nodes
k create clusterrolebinding dev-node-access --clusterrole=node-viewer --serviceaccount=exercise-04:dev-sa
k auth can-i list nodes --as=system:serviceaccount:exercise-04:dev-sa
```{{exec}}

**Why this works**

- Nodes are not namespaced, so permissions on them can only come from a ClusterRole bound with a
  ClusterRoleBinding.
- The ServiceAccount still lives in `exercise-04`, so the subject is `exercise-04:dev-sa`.
- Only `get,list` is granted, so `delete` stays forbidden.

**Common mistakes**

- A Role plus RoleBinding for nodes: it is accepted but grants nothing, and `can-i list nodes` stays
  `no`.
- A ClusterRole bound with a RoleBinding: that limits the permissions to one namespace, and nodes
  are not in any namespace, so the result is again `no`.
- Leaving out the namespace in `--serviceaccount`: the command fails.

**Check it yourself**

```plain
k auth can-i list nodes --as=system:serviceaccount:exercise-04:dev-sa
k auth can-i delete nodes --as=system:serviceaccount:exercise-04:dev-sa
```{{exec}}

</details>
