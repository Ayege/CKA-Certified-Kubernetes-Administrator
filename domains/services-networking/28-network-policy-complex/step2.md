## Task

1. In `backend`, policy `allow-frontend`: pods with `tier=backend` accept traffic **only** from the
   `frontend` namespace, **only** on TCP 8080
2. In `database`, policy `allow-backend`: pods with `tier=database` accept traffic **only** from the
   `backend` namespace, **only** on TCP 6379

<details><summary>Hint</summary>

Cross-namespace means `namespaceSelector` against the `name=` label already on each namespace. A
bare `podSelector` inside `from` only ever matches the policy's own namespace.

</details>

<details><summary>Solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: allow-frontend, namespace: backend}
spec:
  podSelector:
    matchLabels: {tier: backend}
  policyTypes: [Ingress]
  ingress:
  - from:
    - namespaceSelector:
        matchLabels: {name: frontend}
    ports:
    - {protocol: TCP, port: 8080}
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: allow-backend, namespace: database}
spec:
  podSelector:
    matchLabels: {tier: database}
  policyTypes: [Ingress]
  ingress:
  - from:
    - namespaceSelector:
        matchLabels: {name: backend}
    ports:
    - {protocol: TCP, port: 6379}
EOF
```{{exec}}

</details>
