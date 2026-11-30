## Task

Security now wants an egress lockdown in `frontend`: pods there may only send traffic to the
`backend` namespace on TCP 8080. They still need DNS to find the backend Service by name.

In namespace `frontend`, create NetworkPolicy `frontend-egress` that:

1. selects **all** pods in `frontend`
2. is an `Egress` policy
3. allows egress to the `backend` namespace (label `name=backend`) on TCP port `8080`
4. allows DNS egress on port `53` over **both** `UDP` and `TCP`

<details><summary>What the checker verifies</summary>

- NetworkPolicy `frontend/frontend-egress` exists.
- Its `podSelector` is empty (`{}`), so it selects all pods.
- `policyTypes` includes `Egress`.
- At least one egress rule allows port `8080`.
- That 8080 rule's `to` contains a `namespaceSelector` with `name: backend`.
- Some egress rule allows port `53` over `UDP`.
- Some egress rule allows port `53` over `TCP`.
- Info only: it tries `getent hosts backend-api.backend.svc.cluster.local` from `frontend-web` to show
  whether DNS still resolves.

</details>

<details><summary>Hint</summary>

- As soon as a pod is selected by an egress policy, all unlisted egress is denied, **including
  DNS** to CoreDNS in `kube-system`.
- Write two rules: one with `to` plus port 8080, and one with only `ports` (53/UDP and 53/TCP). A
  rule with no `to` allows those ports to any destination. That is acceptable and is what most exam
  answers do.
- Docs: [Network Policies](https://kubernetes.io/docs/concepts/services-networking/network-policies/),
  [DNS for Services and Pods](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/).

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
k -n frontend describe netpol frontend-egress
```{{exec}}

**Why this works**

- `policyTypes: [Egress]` isolates outbound traffic from every pod in `frontend`. Only the listed
  rules get through.
- Rule 1 allows TCP 8080 to pods in namespaces labelled `name=backend`.
- Rule 2 has no `to`, so it matches any destination, but only on port 53. DNS normally uses UDP, and
  falls back to TCP for large responses, so both are needed.
- Without rule 2, `curl backend-api.backend:8080` fails at name resolution, before any packet reaches
  the backend. It looks like a backend problem but is not.
- Ingress into `frontend` is untouched, because `Ingress` is not in `policyTypes`.

**Common mistakes**

- Forgetting DNS. The symptom is `could not resolve host` or a hanging lookup, not a connection
  error.
- Allowing only UDP 53. It mostly works, then fails on large answers. The checker requires both.
- Putting the DNS ports inside the 8080 rule. Then DNS is only allowed **to the backend namespace**,
  where CoreDNS does not run.
- Adding `Ingress` to `policyTypes` with no ingress rules. That silently blocks all inbound traffic
  to `frontend`.

**Check it yourself**

```plain
k -n frontend exec frontend-web -- getent hosts backend-api.backend.svc.cluster.local
k -n frontend exec frontend-web -- curl -s -m 3 -o /dev/null -w '%{http_code}\n' backend-api.backend:8080
k -n frontend exec frontend-web -- curl -s -m 3 https://kubernetes.io >/dev/null || echo "internet blocked (expected if CNI enforces)"
```{{exec}}

</details>
