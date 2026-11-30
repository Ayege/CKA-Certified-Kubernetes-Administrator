## Done

Debugging an Ingress with no address, in order:

1. `k get ingressclass` — does your `ingressClassName` match one that exists?
2. Is a controller actually running? `k get pods -A | grep ingress`
3. `k get endpoints <service>` — an Ingress pointing at a Service with no endpoints returns 503,
   and the Ingress itself looks fine.

Service port vs target port is the other classic: the Ingress references the **Service** port
(8080 here), while the container listens on 80. The Service does the translation.
