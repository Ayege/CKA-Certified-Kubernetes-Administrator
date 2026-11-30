## Task

Expose a small web app through Gateway API instead of an Ingress. All objects go in namespace
`exercise-15`, which already exists. A GatewayClass has been installed for you.

1. Find the existing GatewayClass: `k get gatewayclass`
2. Gateway `web-gateway` that uses that GatewayClass, with one listener: name `http`, port `80`,
   protocol `HTTP`
3. Deployment `web`: image `nginx:1.28`, `2` replicas
4. ClusterIP Service `web-svc` on port `80`, selecting the `web` pods
5. HTTPRoute `web-route` with `web-gateway` as its `parentRefs` entry, one rule matching path
   prefix `/` and forwarding to `web-svc` port `80`

<details><summary>What the checker verifies</summary>

- The Gateway API CRDs are installed and namespace `exercise-15` exists
- At least one GatewayClass exists
- Gateway `web-gateway` exists, and its `gatewayClassName` matches a real GatewayClass
- Its first listener is on port `80` with protocol `HTTP`
- Deployment `web` has `2` replicas
- Service `web-svc` exposes port `80`
- HTTPRoute `web-route` exists, and its first `parentRefs` entry is `web-gateway`
- Its first rule matches `PathPrefix` `/`
- Its first backend is `web-svc` on port `80`
- (info only) The Gateway's `Programmed` status is printed, and `False` is expected without a controller

</details>

<details><summary>Hint</summary>

The Deployment and Service are quick imperative commands (`k create deployment`, `k expose`). For the
Gateway and HTTPRoute, use `apiVersion: gateway.networking.k8s.io/v1` and copy the examples from the
docs. `k explain gateway.spec.listeners` and `k explain httproute.spec.rules` work too, because the
CRDs are installed.
Docs: [Gateway API](https://kubernetes.io/docs/concepts/services-networking/gateway/),
[HTTPRoute](https://gateway-api.sigs.k8s.io/api-types/httproute/),
[HTTP routing guide](https://gateway-api.sigs.k8s.io/guides/http-routing/).

</details>

<details><summary>Solution</summary>

```plain
k get gatewayclass
k -n exercise-15 create deployment web --image=nginx:1.28 --replicas=2
k -n exercise-15 expose deployment web --name=web-svc --port=80

cat <<'EOF' | k apply -f -
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: {name: web-gateway, namespace: exercise-15}
spec:
  gatewayClassName: cka-gateway
  listeners:
  - name: http
    port: 80
    protocol: HTTP
    allowedRoutes:
      namespaces: {from: Same}
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: {name: web-route, namespace: exercise-15}
spec:
  parentRefs:
  - name: web-gateway
  rules:
  - matches:
    - path: {type: PathPrefix, value: /}
    backendRefs:
    - {name: web-svc, port: 80}
EOF
```{{exec}}

**Why this works**

- `gatewayClassName: cka-gateway` binds the Gateway to the controller that the class names. The name
  must match an existing GatewayClass exactly.
- A listener is one port + protocol pair. `allowedRoutes.namespaces.from: Same` lets routes in the
  Gateway's own namespace attach (this is also the default).
- `parentRefs` is what attaches the HTTPRoute to the Gateway. Without the namespace field, it looks
  for the Gateway in the route's own namespace.
- `PathPrefix /` matches every path. `backendRefs` names a Service and a port, just like an Ingress
  backend.
- `k expose deployment web --name=web-svc --port=80` copies the Deployment's `app=web` selector into
  the Service.

**Common mistakes**

- A misspelled `gatewayClassName` or `parentRefs.name`: nothing errors at apply time, the route is
  just never attached. `k describe httproute web-route` shows `Accepted: False` in the status.
- Putting the HTTPRoute in a different namespace than the Gateway without allowing it via
  `allowedRoutes` and a namespaced `parentRefs`.
- Using the old `v1beta1` API from outdated blog posts. `v1` is current for Gateway and HTTPRoute.
- Expecting traffic to flow: without a controller there is no data plane, so `curl` to the Gateway
  will not work in this lab.

**Check it yourself**

```plain
k -n exercise-15 get gateway,httproute,deploy,svc
k -n exercise-15 get httproute web-route -o jsonpath='{.spec.parentRefs[0].name} {.spec.rules[0].backendRefs[0].name}{"\n"}'
k -n exercise-15 describe gateway web-gateway | tail -15
```{{exec}}

</details>
