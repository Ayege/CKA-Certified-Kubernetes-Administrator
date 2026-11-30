## Task

Security now wants egress lockdown in `frontend`: pods there may only send traffic to the `backend`
namespace on TCP 8080.

Create `frontend-egress` in `frontend` that:

- selects all pods
- allows egress to the `backend` namespace on TCP 8080
- allows DNS egress on **UDP and TCP** port 53

<details><summary>Hint</summary>

The moment a pod is selected by any egress policy, everything unlisted is denied — including DNS.
Allowing port 53 to all destinations (omit `to:` entirely) is acceptable and is what most exam
answers do.

```plain
k -n frontend exec frontend-web -- getent hosts backend-api.backend.svc.cluster.local
```{{copy}}

</details>

<details><summary>Solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: frontend-egress, namespace: frontend}
spec:
  podSelector: {}
  policyTypes: [Egress]
  egress:
  - to:
    - namespaceSelector:
        matchLabels: {name: backend}
    ports:
    - {protocol: TCP, port: 8080}
  - ports:
    - {protocol: UDP, port: 53}
    - {protocol: TCP, port: 53}
EOF
```{{exec}}

</details>
