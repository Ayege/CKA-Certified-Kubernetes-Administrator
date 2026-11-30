## Task

Now open exactly the two paths the application needs. Each tier accepts traffic only from the tier
directly in front of it.

1. In namespace `backend`, create NetworkPolicy `allow-frontend`:
   - selects pods labelled `tier=backend`
   - allows ingress **only** from the `frontend` namespace (namespace label `name=frontend`)
   - **only** on TCP port `8080`
2. In namespace `database`, create NetworkPolicy `allow-backend`:
   - selects pods labelled `tier=database`
   - allows ingress **only** from the `backend` namespace (namespace label `name=backend`)
   - **only** on TCP port `6379`

Keep the `default-deny` policies from step 1.

<details><summary>What the checker verifies</summary>

For `backend/allow-frontend` and `database/allow-backend`:

- The policy exists.
- `podSelector.matchLabels.tier` is `backend` or `database` respectively.
- The first ingress rule's first source is a `namespaceSelector` with `name: frontend` or
  `name: backend` respectively.
- That rule has **exactly one** source (no extra `podSelector` or `ipBlock` entries that would widen
  it).
- The first port is `8080` or `6379` respectively.
- The protocol is `TCP` (or omitted, which defaults to TCP).

</details>

<details><summary>Hint</summary>

- Cross-namespace sources need `namespaceSelector`, matched against the `name=` label already on each
  namespace (`k get ns --show-labels`).
- A bare `podSelector` inside `from` only matches pods in the **policy's own** namespace.
- `ports` sits next to `from` in the same rule, so both conditions must hold.
- Docs: [Behavior of to and from selectors](https://kubernetes.io/docs/concepts/services-networking/network-policies/#behavior-of-to-and-from-selectors),
  [Declare Network Policy](https://kubernetes.io/docs/tasks/administer-cluster/declare-network-policy/).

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
k get netpol -A
```{{exec}}

**Why this works**

- `podSelector` at the top of `spec` picks which pods the policy **protects**. The selector inside
  `from` picks who may **connect**.
- `namespaceSelector: {matchLabels: {name: frontend}}` allows every pod in any namespace carrying
  that label, which here is just `frontend`.
- `from` and `ports` in the same list item are ANDed: traffic must come from that namespace **and**
  hit that port.
- Your allows combine with `default-deny` as a union, so the result is "deny everything except
  this".
- Port note: a NetworkPolicy matches the port traffic arrives on **at the pod** (after the Service
  has translated it), so it must be the container port, not the Service port. Here they are the
  same: `backend-api` listens on `8080` and its Service forwards `8080 -> 8080`. When they differ,
  always use the `targetPort`.

**Common mistakes**

- Using `podSelector: {matchLabels: {tier: frontend}}` alone in `from`. It looks in `backend` for
  frontend pods, finds none, and blocks everything.
- Writing `- namespaceSelector: ...` and `- podSelector: ...` as **two** list items. That is OR, so it
  allows far more than intended. As one item without the second dash, it is AND.
- Putting the policy in the source namespace. Ingress policies live in the **destination**
  namespace.
- Forgetting `ports`, which allows every port from that namespace.

**Check it yourself**

```plain
k -n backend describe netpol allow-frontend
k -n database describe netpol allow-backend
k get ns --show-labels | grep -E 'frontend|backend|database'
```{{exec}}

</details>
