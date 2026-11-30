## Done

**Takeaways**

- A pod becomes isolated for a direction only when some policy selects it with that policy type.
  Then only what you list is allowed.
- Inside one rule, `from` and `ports` are AND-ed. Separate list items are OR-ed. Indentation decides
  which one you wrote.
- Ingress is checked at the destination, egress at the source. If either side denies, the packet is
  dropped: a perfect ingress rule is useless when the sender has default-deny egress.
- As soon as a pod is selected by an egress policy, its DNS is blocked unless you allow port 53.

**Fastest exam commands**

```plain
k -n <ns> get pods --show-labels            # find the labels to select on
k -n <ns> describe netpol <name>            # read back what you actually wrote
k -n <ns> exec <src> -- curl -s -m 3 <svc>  # timeout = dropped, refused = reached
```{{copy}}

**Docs**

- [Network Policies](https://kubernetes.io/docs/concepts/services-networking/network-policies/)
- [Behavior of to and from selectors](https://kubernetes.io/docs/concepts/services-networking/network-policies/#behavior-of-to-and-from-selectors)
- [Declare Network Policy](https://kubernetes.io/docs/tasks/administer-cluster/declare-network-policy/)
