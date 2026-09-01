## 19 — Classic Ingress

ingress-nginx is being installed in the background. Wait for this before starting:

```plain
k -n ingress-nginx get pods
```{{copy}}

The two things that break Ingress questions:

- **`ingressClassName`** is required. Without it, no controller claims your Ingress and it sits with
  no address forever.
- **`pathType`** is required per path. `Prefix` matches path segments; `Exact` matches the whole
  path. Omitting it is a validation error, not a default.
