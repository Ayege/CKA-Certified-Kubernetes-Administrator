## Done

`kubectl kustomize <dir>` renders without applying. Use it every time — it turns a failed apply into
a visible diff, and it costs two seconds.

Overlay fields worth knowing: `namespace`, `namePrefix`/`nameSuffix`, `replicas`, `images`,
`labels`, `patches`, `configMapGenerator`.
