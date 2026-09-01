## 30 — TLS Configuration Update

A deployment `secure-app` in `exercise-30` serves HTTPS with a self-signed cert. Its nginx config
comes from a ConfigMap mounted as a file, and it currently allows **only TLSv1.3**. A legacy client
needs TLSv1.2.

The exam-relevant mechanic is not the TLS itself — it is that **a mounted ConfigMap change does not
restart the pods**. The file inside the container updates within a minute or two, but nginx has
already read its config at startup. You have to trigger a rollout.

Check the current state:

```plain
k -n exercise-30 get cm nginx-tls-conf -o jsonpath='{.data.default\.conf}'
```{{copy}}
