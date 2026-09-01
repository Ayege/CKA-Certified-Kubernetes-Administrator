## 15 — Gateway API

Gateway API splits what Ingress crammed into one object:

- **GatewayClass** — the controller implementation. Cluster-scoped, usually pre-existing.
- **Gateway** — the actual listener: ports, protocols, hostnames. Owned by the infra team.
- **HTTPRoute** — the routing rules, attached to a Gateway via `parentRefs`. Owned by app teams.

The CRDs are installed for you in the background. There is **no controller** running, so the
Gateway will not get a real address and `Programmed` will stay `False`. That is expected here — the
exam tests whether you can write and attach the objects correctly, and that is what is graded.
