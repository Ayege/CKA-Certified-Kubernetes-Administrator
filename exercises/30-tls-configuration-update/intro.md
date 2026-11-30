## 30 — TLS Configuration Update

Most apps get their config from a **ConfigMap**, injected either as environment variables or as
files on a volume. Changing the ConfigMap is easy. Getting the running process to use the new
value is the part people get wrong, on the exam and in production.

Setup has already deployed this in namespace `exercise-30`:

- Deployment `secure-app` (nginx) serving HTTPS on port `8443` with a self-signed certificate
- Secret `secure-app-tls` (the cert and key), mounted at `/etc/nginx/tls`
- ConfigMap `nginx-tls-conf`, mounted as `/etc/nginx/conf.d/default.conf`. It currently allows **only
  TLSv1.3**.
- Service `secure-app` on port `8443`

A legacy client needs TLSv1.2. The exam-relevant mechanic is not the TLS itself. It is that **a
mounted ConfigMap change does not restart the pods**. The file inside the container updates within a
minute or so, but nginx read its config at startup. You have to trigger a rollout.

**What you will do**

1. Allow TLSv1.2 in the ConfigMap and roll the deployment so nginx picks it up.
2. Prove both TLS versions work from inside the cluster and record the result.

The terminal waits until setup has finished. To see the current config:

```plain
k -n exercise-30 get cm nginx-tls-conf -o jsonpath='{.data.default\.conf}'
```{{copy}}
