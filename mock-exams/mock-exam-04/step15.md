### Q15 — 7 points · Services & Networking

The Deployment `nginx-static` in namespace `nginx-static` serves HTTPS. Its configuration comes from
the ConfigMap `nginx-config`, which allows TLSv1.2 and TLSv1.3, and its certificate from a TLS
Secret. The Service `nginx-static` exposes it.

1. Change the configuration so only **TLSv1.3** is accepted
2. Add the Service's IP address to `/etc/hosts` under the name `ckaquestion.k8s.local`
3. Make sure this is the result:

```plain
curl -vk --tls-max 1.2 https://ckaquestion.k8s.local   # must fail
curl -vk --tlsv1.3 https://ckaquestion.k8s.local       # must work
```

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
