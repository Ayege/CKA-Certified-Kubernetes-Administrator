### Q10 — 7 points · Services & Networking

A web application in namespace `default` is published by the Ingress `web`. Migrate it to the
Gateway API, keeping the existing HTTPS setup.

1. Create a Gateway `web-gateway` with hostname `gateway.web.k8s.local` that keeps the TLS and
   listener configuration of the Ingress `web`
2. Create an HTTPRoute `web-route` with hostname `gateway.web.k8s.local` that keeps the routing rules
   of the Ingress `web`

A GatewayClass `nginx-class` is already installed. Its controller is not running in this lab, so
the Gateway will not become `Programmed`. The objects are what is graded.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
