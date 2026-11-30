## Done

**Takeaways**

- Base = reusable manifests with no environment details. Overlay = `resources: [../../base]` plus
  transformers.
- `kubectl kustomize <dir>` renders and `kubectl apply -k <dir>` applies. Always render first.
- Overlay fields worth knowing: `namespace`, `namePrefix`/`nameSuffix`, `replicas`, `images`,
  `labels` (or `commonLabels`), `patches`, `configMapGenerator`, `secretGenerator`.
- Labels that reach selectors cannot be added to an existing Deployment, because selectors are
  immutable.

**Fastest exam commands**

```plain
k kustomize <overlay-dir>
k apply -k <overlay-dir>
k delete -k <overlay-dir>
```{{copy}}

**Docs**

- [Declarative Management of Kubernetes Objects Using Kustomize](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/)
- [Managing Kubernetes Objects](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/)
