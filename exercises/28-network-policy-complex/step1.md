## Task

Create a NetworkPolicy `default-deny` in **each** of `backend` and `database` denying all ingress to
every pod in that namespace. Do not touch egress yet.

<details><summary>Hint</summary>

An empty `podSelector: {}` selects every pod. `policyTypes: [Ingress]` with no `ingress:` rules
denies everything.

</details>

<details><summary>Solution</summary>

```plain
for ns in backend database; do
cat <<EOF | k apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: default-deny, namespace: $ns}
spec:
  podSelector: {}
  policyTypes: [Ingress]
EOF
done
```{{exec}}

</details>
