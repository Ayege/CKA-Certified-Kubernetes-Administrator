## Task

In namespace `exercise-04`:

1. ServiceAccount `dev-sa`
2. Role `pod-manager`: `get,list,watch,create,delete` on **pods**; `get,list` on **services**
3. RoleBinding `dev-pod-access` binding the Role to the SA

Confirm `dev-sa` can list pods in `exercise-04` but not in `default`.

<details><summary>Solution</summary>

```plain
k create ns exercise-04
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

</details>
