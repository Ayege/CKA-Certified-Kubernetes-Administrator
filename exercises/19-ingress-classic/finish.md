## Done

Takeaways:

- An Ingress needs a controller **and** a matching `ingressClassName`. If either is missing, it
  never gets an address.
- The backend references the **Service** port. The Service's `targetPort` maps that to the
  container port.
- Every path needs a `pathType`. `Prefix` matches path segments, and the longest match wins.
- An Ingress can only route to Services in its own namespace.

Debugging an Ingress, in order:

1. `k get ingressclass`: does your `ingressClassName` exist?
2. `k get pods -A | grep ingress`: is a controller running?
3. `k get endpoints <service>`: an empty endpoints list means 503s even though the Ingress looks fine.

Fastest exam command:

```plain
k create ingress NAME -n NS --class=nginx --rule="/api*=api-service:8080" --rule="/*=web-service:80"
```{{copy}}

### Docs

- [Ingress](https://kubernetes.io/docs/concepts/services-networking/ingress/)
- [Ingress path types](https://kubernetes.io/docs/concepts/services-networking/ingress/#path-types)
- [Ingress Controllers](https://kubernetes.io/docs/concepts/services-networking/ingress-controllers/)
- [Service](https://kubernetes.io/docs/concepts/services-networking/service/)
- [kubectl create ingress](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_create/kubectl_create_ingress/)
