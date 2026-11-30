## Done

**Takeaways**

- Role + RoleBinding = permissions in one namespace. ClusterRole + ClusterRoleBinding = cluster-wide,
  and the only way to grant access to cluster-scoped resources such as nodes.
- The core group is `""`. Deployments, StatefulSets and DaemonSets are in `apps`.
- Subresources (`deployments/scale`, `pods/log`, `pods/exec`) need their own entries in `resources:`.
- Always test both directions: what should be allowed, and what should not (`delete`, other
  namespaces).

**Fastest exam commands**

```plain
k create role <name> -n <ns> --verb=get,list --resource=pods
k create rolebinding <name> -n <ns> --role=<role> --serviceaccount=<ns>:<sa>
k auth can-i --list --as=system:serviceaccount:<ns>:<sa> -n <ns>
```{{copy}}

When the answer is unexpectedly `no`, check in this order: does the ServiceAccount exist, is the
`--as` string exact, is the apiGroup right, is it a subresource, is the binding in the right
namespace.

**Docs**

- [Using RBAC Authorization](https://kubernetes.io/docs/reference/access-authn-authz/rbac/)
- [Referring to resources (subresources)](https://kubernetes.io/docs/reference/access-authn-authz/rbac/#referring-to-resources)
- [Configure Service Accounts for Pods](https://kubernetes.io/docs/tasks/configure-pod-container/configure-service-account/)
- [Authorization: checking API access](https://kubernetes.io/docs/reference/access-authn-authz/authorization/#checking-api-access)
