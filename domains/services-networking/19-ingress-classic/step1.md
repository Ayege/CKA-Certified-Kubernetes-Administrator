## Task

In namespace `exercise-19`:

1. Deployment `web-app` — `nginx:1.28`, 2 replicas, serving port 80
2. Deployment `api-app` — `nginx:1.28`, 2 replicas, serving port 80
3. ClusterIP Service `web-service` on port 80 → `web-app`
4. ClusterIP Service `api-service` on port 8080 → `api-app`'s port 80
5. Ingress `app-ingress` with `ingressClassName: nginx` routing:
   - `/api` → `api-service:8080`
   - `/` → `web-service:80`

<details><summary>Hint</summary>

Order matters conceptually but nginx sorts by specificity, so `/api` wins over `/` regardless. Both
paths need `pathType: Prefix`.

For the service on 8080 pointing at a container on 80:
`k expose deploy api-app --name=api-service --port=8080 --target-port=80`

</details>

<details><summary>Solution</summary>

```plain
k create ns exercise-19
k -n exercise-19 create deployment web-app --image=nginx:1.28 --replicas=2
k -n exercise-19 create deployment api-app --image=nginx:1.28 --replicas=2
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
k -n exercise-19 describe ingress app-ingress
```{{exec}}

</details>
