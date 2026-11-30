## Task

Start from zero trust: nothing may reach the backend or database tiers until you open specific
paths in step 2.

1. In namespace `backend`, create a NetworkPolicy named `default-deny` that selects **every** pod in
   the namespace and denies **all ingress**.
2. In namespace `database`, create an identical NetworkPolicy, also named `default-deny`.

Do not add egress rules yet. The namespaces already exist.

<details><summary>What the checker verifies</summary>

For each of `backend` and `database`:

- NetworkPolicy `default-deny` exists.
- Its `podSelector` is empty (`{}`), so it selects all pods.
- `policyTypes` includes `Ingress`.
- It has **no** ingress rules, which makes it a true deny-all rather than an allow rule.

</details>

<details><summary>Hint</summary>

- An empty `podSelector: {}` selects every pod in the policy's namespace.
- `policyTypes: [Ingress]` with no `ingress:` section at all means "isolate for ingress, allow
  nothing".
- There is no imperative `kubectl create networkpolicy`. Copy the docs example and edit it.
- Docs: [Default deny all ingress traffic](https://kubernetes.io/docs/concepts/services-networking/network-policies/#default-deny-all-ingress-traffic).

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
k get netpol -A
```{{exec}}

**Why this works**

- `podSelector: {}` matches every pod in the namespace, including pods created later.
- Listing `Ingress` in `policyTypes` makes the selected pods isolated for ingress. With zero
  `ingress` rules, the allow-list is empty, so all inbound traffic is dropped.
- Egress is left out of `policyTypes`, so outbound traffic from these pods is unaffected.
- Policies are additive (they combine as a union of allows). The allow rules you add in step 2
  punch holes in this deny without editing it.
- The heredoc is unquoted so `$ns` expands on each loop pass.

**Common mistakes**

- Writing `ingress: [{}]`. That is one empty rule, which means **allow all**: the opposite of what
  you want. The checker fails with "has no ingress rules".
- Creating the policy only in `backend`. Each namespace needs its own: a policy only applies inside
  its own namespace.
- Leaving out `policyTypes`. It then defaults from the rules present, which is fine here, but
  being explicit is safer and is what graders expect.

**Check it yourself**

```plain
k -n backend describe netpol default-deny
k -n frontend exec frontend-web -- curl -s -m 3 backend-api.backend:8080 || echo "blocked (timeout)"
```{{exec}}

A timeout means your CNI enforces policy. A response means it does not; the spec is still what is
graded.

</details>
