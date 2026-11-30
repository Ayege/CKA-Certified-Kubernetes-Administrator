### Q14 — 7 points · Create an Ingress

In namespace `q14`, Service `web-svc` (selector `app=web`) listens on port `8080`.

Create an Ingress `web-ingress` in namespace `q14` (API `networking.k8s.io/v1`) that routes:

- host `web.example.com`
- path `/` with `pathType: Prefix`
- to Service `web-svc` on port `8080`

No ingress controller is installed, so the Ingress gets no address. Only the object is graded.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
