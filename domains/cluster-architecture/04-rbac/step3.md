## Task — the one people fail

A developer using `dev-sa` needs `kubectl scale deployment` in `exercise-04`. That is not a verb on
`deployments` — it is `patch`/`update` on **`deployments/scale`** in the `apps` group.

Extend the `pod-manager` Role so `dev-sa` can:

- `get,list` **deployments** (apps)
- `patch,update` **deployments/scale**

It must still **not** be able to `delete` deployments.

<details><summary>Solution</summary>

Append two rules with `k edit role pod-manager -n exercise-04`, or re-apply:

```plain
k -n exercise-04 patch role pod-manager --type=json -p '[
 {"op":"add","path":"/rules/-","value":{"apiGroups":["apps"],"resources":["deployments"],"verbs":["get","list"]}},
 {"op":"add","path":"/rules/-","value":{"apiGroups":["apps"],"resources":["deployments/scale"],"verbs":["patch","update"]}}]'
```{{exec}}

</details>
