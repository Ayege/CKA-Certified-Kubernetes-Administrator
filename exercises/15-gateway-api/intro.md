## 15 — Gateway API

Gateway API is the successor to Ingress. It splits what Ingress crammed into one object into three
roles:

- **GatewayClass**: which controller implements the gateways. Cluster-scoped and usually installed by
  the platform team.
- **Gateway**: the actual listener (ports, protocols, hostnames). Owned by the infrastructure team.
- **HTTPRoute**: the routing rules, attached to a Gateway via `parentRefs`. Owned by application teams.

On the exam you are expected to write a Gateway and an HTTPRoute that attach correctly and route to a
Service. Migrating an Ingress to Gateway API is a typical phrasing.

**What you will do**

1. Create a Gateway, a backend Deployment and Service, and an HTTPRoute that sends `/` to that
   Service

The terminal waits until setup has finished. Setup installs the Gateway API CRDs (v1.2.1), creates
GatewayClass `cka-gateway` and namespace `exercise-15`.

**Caveat:** no Gateway controller is running, so the Gateway never gets an address and its
`Programmed` condition stays `False`. That is expected here. The checker grades whether the objects
are written and attached correctly, which is what the exam tests.
