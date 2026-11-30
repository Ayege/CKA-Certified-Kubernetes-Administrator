## Done

Mapping from the old model, which is how exam questions tend to be phrased:

| Ingress | Gateway API |
|---|---|
| `ingressClassName` | `GatewayClass` + `gatewayClassName` |
| Ingress `rules[].http.paths` | `HTTPRoute.spec.rules` |
| `backend.service` | `backendRefs` |
| implicit attachment | explicit `parentRefs` |

The attachment is the part that breaks: an HTTPRoute with a wrong `parentRefs` name, or in a
namespace the Gateway's `allowedRoutes` does not permit, is silently ignored. Check
`k describe httproute` — the status conditions tell you whether it actually bound.
