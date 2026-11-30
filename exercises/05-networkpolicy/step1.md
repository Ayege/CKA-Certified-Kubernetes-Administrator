## Task

The backend should only accept traffic from the frontend. Anything else in the namespace, such as
the `attacker` pod, must be blocked.

Namespace `exercise-05` already contains three pods, all `nginx:1.27` listening on port 80, and a
Service `backend` on port 80:

| pod | label |
|---|---|
| `frontend` | `role=frontend` |
| `backend` | `role=backend` |
| `attacker` | `role=attacker` |

Create NetworkPolicy `backend-policy` in namespace `exercise-05` that:

1. Applies to pods with label `role=backend`
2. Allows ingress **only** from pods with label `role=frontend`, **only** on TCP port `80`
3. Declares both `Ingress` and `Egress` policy types, and allows egress to DNS on port `53`
   (without it, name resolution from the backend stops working)

<details><summary>What the checker verifies</summary>

- NetworkPolicy `backend-policy` exists in `exercise-05`
- `spec.podSelector` selects `role=backend`
- `policyTypes` includes `Ingress` and `Egress`
- The first ingress rule has exactly one source, a podSelector for `role=frontend`
- That rule is limited to port `80`, protocol TCP
- At least one egress rule allows port `53`
- (Info only) whether DNS still resolves from `frontend`

</details>

<details><summary>Hint</summary>

There is no imperative command for NetworkPolicies, so copy the example from the docs and edit it.
The fields to fill are `spec.podSelector`, `spec.policyTypes`, `spec.ingress[].from[].podSelector`,
`spec.ingress[].ports` and `spec.egress[].ports`.
Docs: [Network Policies: The NetworkPolicy resource](https://kubernetes.io/docs/concepts/services-networking/network-policies/#networkpolicy-resource).

Test it:

```plain
k -n exercise-05 exec frontend -- curl -s -m 3 -o /dev/null -w '%{http_code}\n' backend
k -n exercise-05 exec attacker -- curl -s -m 3 -o /dev/null -w '%{http_code}\n' backend
```{{copy}}

The first should print `200`. The second should hang until the timeout. A **timeout** means the
policy dropped the traffic; **connection refused** means it got through and nothing was listening.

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
    - {protocol: TCP, port: 53}
EOF
```{{exec}}

**Why this works**

- `spec.podSelector` picks the pods the policy protects: the backend. Pods not selected by any
  policy keep their default allow-all behaviour.
- The ingress rule's `from` has one `podSelector`. With no `namespaceSelector`, it means "pods with
  this label in the same namespace".
- `from` and `ports` sit in the **same** rule, so traffic must match both: from the frontend **and**
  on TCP 80.
- Listing `Egress` in `policyTypes` makes the backend default-deny for outgoing traffic. The egress
  rule with no `to` allows port 53 to any destination, which is what DNS needs. DNS normally uses UDP;
  TCP 53 is used for large responses, so allowing both is the safe habit.

**Common mistakes**

- Writing `- podSelector:` and `- ports:` as two separate list items under `ingress`: that creates
  two rules OR'ed together, so any pod could reach port 80. The checker sees two rules or a missing
  source.
- Selecting the frontend in `spec.podSelector` instead of the backend: you protect the wrong pod.
- Adding `Egress` without the DNS rule: the backend can no longer resolve any name.
- Testing with `ping`: ICMP is not TCP 80, so the result tells you nothing about this policy.

**Check it yourself**

```plain
k -n exercise-05 describe netpol backend-policy
k -n exercise-05 exec frontend -- curl -s -m 3 -o /dev/null -w '%{http_code}\n' backend
```{{exec}}

</details>
