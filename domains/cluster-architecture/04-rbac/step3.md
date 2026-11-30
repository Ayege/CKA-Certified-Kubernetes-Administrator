## Task — the one people fail

A developer using `dev-sa` needs to run `kubectl scale deployment` in `exercise-04`. Scaling is not a
verb on `deployments`: `kubectl scale` sends a `patch` (or `update`) to the **`deployments/scale`
subresource** in the `apps` API group.

Extend the existing Role `pod-manager` in namespace `exercise-04` so that `dev-sa` can also:

1. `get` and `list` **deployments** (API group `apps`)
2. `patch` and `update` **deployments/scale** (API group `apps`)

`dev-sa` must still **not** be able to `delete` deployments, and the existing pod and service rules
must keep working.

<details><summary>What the checker verifies</summary>

- `dev-sa` can `list` deployments in `exercise-04`
- `dev-sa` can `patch` and `update` `deployments/scale` in `exercise-04`
- `dev-sa` **cannot** `delete` deployments
- `dev-sa` can still `list` pods (the original rules are intact)

</details>

<details><summary>Hint</summary>

Add two rules to the Role with `k edit role pod-manager -n exercise-04`, or with a JSON patch that
appends to `/rules/-`. Subresources are written `resource/subresource` in `resources:`.
Docs: [Using RBAC Authorization: Referring to resources](https://kubernetes.io/docs/reference/access-authn-authz/rbac/#referring-to-resources).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-04 patch role pod-manager --type=json -p '[
 {"op":"add","path":"/rules/-","value":{"apiGroups":["apps"],"resources":["deployments"],"verbs":["get","list"]}},
 {"op":"add","path":"/rules/-","value":{"apiGroups":["apps"],"resources":["deployments/scale"],"verbs":["patch","update"]}}]'
```{{exec}}

**Why this works**

- Deployments belong to the `apps` group, not the core `""` group.
- `deployments/scale` is a separate resource as far as RBAC is concerned. `kubectl scale` talks to
  that subresource, so a rule on `deployments` alone does not allow scaling. The `get,list` rule on
  `deployments` lets the developer see what they are scaling.
- `"op":"add","path":"/rules/-"` appends to the end of the `rules` list, so the existing pod and
  service rules are untouched. `k edit` achieves the same thing interactively.
- `delete` is never listed for deployments, so it stays forbidden.

**Common mistakes**

- Granting `patch` on `deployments` instead of `deployments/scale`: scaling still fails with
  "forbidden", and you have let the developer change the whole deployment spec.
- Reaching for `resources: ["*"]` / `verbs: ["*"]`: it over-grants, including `delete`, and the
  "cannot delete deployments" check fails.
- `apiGroups: [""]` for deployments: the rule matches nothing and every check says `no`.
- Replacing the Role with only the new rules (for example `k apply` of a YAML that lists only
  deployments): the pod permissions vanish and the last check fails.

**Check it yourself**

```plain
AS=--as=system:serviceaccount:exercise-04:dev-sa
k auth can-i patch deployments/scale -n exercise-04 $AS
k auth can-i delete deployments -n exercise-04 $AS
k -n exercise-04 get role pod-manager -o yaml
```{{exec}}

</details>
