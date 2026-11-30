## Done

**Takeaways**

- **Ingress is checked at the destination, egress at the source.** If either side denies, the packet
  is dropped. A perfect ingress rule is useless when the sender has default-deny egress.
- **Selecting a pod in an egress policy denies its DNS.** Always add port 53 over UDP **and** TCP.
- **`podSelector` inside `from`/`to` only looks in the policy's own namespace.** Cross-namespace needs
  `namespaceSelector`. Put both in one list item for AND; two items mean OR.
- `ingress: [{}]` allows everything. Leaving out `ingress` entirely denies everything.
- A **timeout** means policy dropped it. **Connection refused** means policy let it through and
  nothing was listening. Do not debug the wrong problem.

**Fastest exam-time commands**

```plain
k get ns --show-labels                     # what namespaceSelector can match
k get pods -n <ns> --show-labels           # what podSelector can match
k -n <ns> describe netpol <name>           # human-readable rule summary
k -n <src-ns> exec <pod> -- curl -s -m 3 <svc>.<dst-ns>:<port>
```{{copy}}

There is no imperative `create networkpolicy`, so keep the docs page open and copy its examples.

**Docs**

- [Network Policies](https://kubernetes.io/docs/concepts/services-networking/network-policies/)
- [Default deny all ingress traffic](https://kubernetes.io/docs/concepts/services-networking/network-policies/#default-deny-all-ingress-traffic)
- [Behavior of to and from selectors](https://kubernetes.io/docs/concepts/services-networking/network-policies/#behavior-of-to-and-from-selectors)
- [Declare Network Policy](https://kubernetes.io/docs/tasks/administer-cluster/declare-network-policy/)
- [DNS for Services and Pods](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/)
