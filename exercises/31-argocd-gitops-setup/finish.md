## Done

**Takeaways**

- Three blocks decide whether an Application works:
  - `source.repoURL` + `path` + `targetRevision`: where the truth lives
  - `destination.server` + `namespace`: where it goes (`https://kubernetes.default.svc` means this
    cluster)
  - `syncPolicy.automated`: without it, Argo CD detects drift and does nothing about it
- `selfHeal: true` makes GitOps enforcing rather than advisory. A manual `kubectl scale` gets
  reverted, which is usually what you want, and occasionally very surprising at 3am.
- The Application lives in `argocd`. Its workload lives in the destination namespace.
- Large upstream manifests (Argo CD, Calico, Prometheus) need `kubectl apply --server-side`.

**Fastest exam-time commands**

```plain
k apply -n argocd --server-side -f <install-url>
k -n argocd get applications
k -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
```{{copy}}

**Docs**

- [Argo CD — Getting Started](https://argo-cd.readthedocs.io/en/stable/getting_started/)
- [Argo CD — Declarative Setup](https://argo-cd.readthedocs.io/en/stable/operator-manual/declarative-setup/)
- [Argo CD — Automated Sync Policy](https://argo-cd.readthedocs.io/en/stable/user-guide/auto_sync/)
- [Argo CD — Sync Options](https://argo-cd.readthedocs.io/en/stable/user-guide/sync-options/)
- [Server-Side Apply](https://kubernetes.io/docs/reference/using-api/server-side-apply/)
- [Custom Resources](https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/)
