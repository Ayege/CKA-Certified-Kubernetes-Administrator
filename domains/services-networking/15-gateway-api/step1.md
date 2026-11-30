## Task

In namespace `exercise-15`:

1. Confirm a GatewayClass exists: `k get gatewayclass`
2. Gateway `web-gateway` referencing that GatewayClass, one listener: name `http`, port 80,
   protocol `HTTP`
3. Deployment `web` — `nginx:1.28`, 2 replicas
4. ClusterIP Service `web-svc` on port 80
5. HTTPRoute `web-route` with `web-gateway` as its `parentRefs` entry, matching path prefix `/`,
   forwarding to `web-svc` port 80

<details><summary>Hint</summary>

`apiVersion: gateway.networking.k8s.io/v1` for all three. The API reference is at
`kubernetes.io/docs` under Services/Networking → Gateway API.

</details>

<details><summary>Solution</summary>

```plain
k create ns exercise-15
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

</details>
