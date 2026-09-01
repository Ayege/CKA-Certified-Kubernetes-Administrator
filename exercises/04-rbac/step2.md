## Task

Nodes are cluster-scoped, so a Role cannot help.

1. ClusterRole `node-viewer`: `get,list` on **nodes**
2. ClusterRoleBinding `dev-node-access` binding it to `dev-sa`

<details><summary>Solution</summary>

```plain
k create clusterrole node-viewer --verb=get,list --resource=nodes
k create clusterrolebinding dev-node-access --clusterrole=node-viewer --serviceaccount=exercise-04:dev-sa
k auth can-i list nodes --as=system:serviceaccount:exercise-04:dev-sa
```{{exec}}

</details>
