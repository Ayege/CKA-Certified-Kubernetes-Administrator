## Done

**Takeaways**

- GatewayClass (which controller) → Gateway (listeners) → HTTPRoute (rules). Each layer references
  the one above it by name.
- Attachment is explicit: `gatewayClassName` on the Gateway, `parentRefs` on the route. A wrong name
  is not an error, the route is just silently ignored.
- `k describe httproute <name>` shows the `Accepted` and `ResolvedRefs` conditions. Read them
  whenever routing "does nothing".
- Without a running controller, `Programmed` stays `False`. In a real cluster, check that first.

Mapping from Ingress, which is how exam questions tend to be phrased:

| Ingress | Gateway API |
|---|---|
| `ingressClassName` | `GatewayClass` + `gatewayClassName` |
| Ingress `rules[].http.paths` | `HTTPRoute.spec.rules[].matches` |
| `backend.service` | `backendRefs` |
| implicit attachment | explicit `parentRefs` |

**Fastest exam commands**

```plain
k get gatewayclass
k explain httproute.spec.rules --recursive | less
k -n <ns> describe httproute <name>
```{{copy}}

**Docs**

- [Gateway API (kubernetes.io concept page)](https://kubernetes.io/docs/concepts/services-networking/gateway/)
- [Gateway](https://gateway-api.sigs.k8s.io/api-types/gateway/)
- [HTTPRoute](https://gateway-api.sigs.k8s.io/api-types/httproute/)
- [HTTP routing guide](https://gateway-api.sigs.k8s.io/guides/http-routing/)
