## Task

Two apps need to share one external entry point: requests to `/api` go to the API, and everything
else goes to the website. Build the backends and the Ingress that routes between them.

Everything goes in namespace `exercise-19`, which already exists.

1. Deployment `web-app`: image `nginx:1.28`, `2` replicas, container port `80`
2. Deployment `api-app`: image `nginx:1.28`, `2` replicas, container port `80`
3. ClusterIP Service `web-service`: port `80` → `web-app` pods on port `80`
4. ClusterIP Service `api-service`: port `8080` → `api-app` pods on port `80`
5. Ingress `app-ingress` with `ingressClassName: nginx` and two rules, both `pathType: Prefix`:
   - `/api` → `api-service`, port `8080`
   - `/` → `web-service`, port `80`

<details><summary>What the checker verifies</summary>

- Namespace `exercise-19` exists
- `web-app` and `api-app` each have 2 replicas
- `web-service` exposes port 80, and `api-service` exposes port 8080
- Ingress `app-ingress` exists and has an `ingressClassName` set
- A `/api` path exists with `pathType: Prefix` and routes to `api-service` port `8080`
- A `/` path exists with `pathType: Prefix` and routes to `web-service` port `80`
- The controller has given the Ingress an address (it waits up to about 60s)
- `web-service` has at least 2 endpoints, so real pods sit behind it

</details>

<details><summary>Hint</summary>

- `k create deployment ... --replicas=2` and `k expose deployment ... --port=... --target-port=...`
  build the backends.
- `k create ingress app-ingress --class=nginx --rule="/api*=api-service:8080" ...` generates an
  Ingress. A trailing `*` on the path makes it `Prefix`. Add `$do` to check the YAML first.
- `k get ingressclass` shows the class name to use.
- Docs: [Ingress](https://kubernetes.io/docs/concepts/services-networking/ingress/) (see
  [Path types](https://kubernetes.io/docs/concepts/services-networking/ingress/#path-types) and
  [Ingress class](https://kubernetes.io/docs/concepts/services-networking/ingress/#ingress-class)).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-19 create deployment web-app --image=nginx:1.28 --replicas=2 --port=80
k -n exercise-19 create deployment api-app --image=nginx:1.28 --replicas=2 --port=80
k -n exercise-19 expose deployment web-app --name=web-service --port=80
k -n exercise-19 expose deployment api-app --name=api-service --port=8080 --target-port=80

cat <<'EOF' | k apply -f -
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata: {name: app-ingress, namespace: exercise-19}
spec:
  ingressClassName: nginx
  rules:
  - http:
      paths:
      - path: /api
        pathType: Prefix
        backend:
          service:
            name: api-service
            port: {number: 8080}
      - path: /
        pathType: Prefix
        backend:
          service:
            name: web-service
            port: {number: 80}
EOF
```{{exec}}

**Why this works**

- `k expose deployment` copies the Deployment's pod selector (`app=web-app` and so on) into the
  Service, so the Service finds the right pods without you writing labels by hand.
- `--port=8080 --target-port=80` is the translation step: clients and the Ingress talk to the
  Service on 8080, and the Service forwards to the container on 80.
- The Ingress backend always names the **Service** port (8080), never the container port.
- `ingressClassName: nginx` matches the IngressClass that ingress-nginx created, so the controller
  picks up this Ingress and writes its node IP into `.status.loadBalancer`.
- With `Prefix`, the longest matching path wins. `/api/users` goes to the API even though `/` also
  matches, and the order you list the paths in doesn't matter.
- No `host:` is set, so the rules apply to requests for any hostname.

**Common mistakes**

- Leaving out `ingressClassName`: the Ingress is accepted but its `ADDRESS` column stays empty forever.
- Pointing the `/api` backend at port `80`: the Service has no port 80, so requests get a 503.
- Leaving out `--target-port` on `api-service`: the Service forwards to 8080 on the pod, where
  nothing listens, so you get connection refused or a 502.
- Creating the Ingress in `default`: it routes nowhere, because an Ingress can only reference
  Services in its own namespace.

**Check it yourself**

```plain
k -n exercise-19 get ingress app-ingress
k -n exercise-19 describe ingress app-ingress | grep -A4 Rules
k -n exercise-19 get endpoints web-service api-service
```{{exec}}

</details>
