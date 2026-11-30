## Task

Namespace `exercise-05` already has three pods, all `nginx:1.27` on port 80:

| pod | label |
|---|---|
| `frontend` | `role=frontend` |
| `backend` | `role=backend` |
| `attacker` | `role=attacker` |

Create a NetworkPolicy `backend-policy` in `exercise-05` that:

- applies to pods with `role=backend`
- allows ingress **only** from pods with `role=frontend`, **only** on TCP 80
- allows egress to DNS on UDP 53 (skip this and name resolution dies)

<details><summary>Hint</summary>

Test it:

```plain
k -n exercise-05 exec frontend -- curl -s -m 3 -o /dev/null -w '%{http_code}\n' backend
k -n exercise-05 exec attacker -- curl -s -m 3 -o /dev/null -w '%{http_code}\n' backend
```{{copy}}

The second should hang until the timeout. A **timeout** means the policy dropped it; **connection
refused** means it got through and nothing was listening.

</details>

<details><summary>Solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: backend-policy, namespace: exercise-05}
spec:
  podSelector:
    matchLabels: {role: backend}
  policyTypes: [Ingress, Egress]
  ingress:
  - from:
    - podSelector:
        matchLabels: {role: frontend}
    ports:
    - {protocol: TCP, port: 80}
  egress:
  - ports:
    - {protocol: UDP, port: 53}
EOF
```{{exec}}

</details>
