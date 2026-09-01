## Done

The three fields that decide whether an Application works:

- `source.repoURL` + `path` + `targetRevision` — where the truth lives
- `destination.server` + `namespace` — where it goes. `https://kubernetes.default.svc` means this
  cluster; a URL is how multi-cluster works.
- `syncPolicy.automated` — without it, Argo CD detects drift and does nothing about it

`selfHeal: true` is what makes GitOps *enforcing* rather than advisory: someone runs
`kubectl scale` by hand, Argo CD notices the divergence from Git and reverts it. That is usually
what you want, and occasionally extremely surprising at 3am.

The initial admin password lives in a secret:

```plain
k -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
```{{copy}}
