## Done

`envFrom` pulls every key at once and is the fastest answer under time pressure. Use explicit
`env.valueFrom.configMapKeyRef` only when the question names a different env var name than the key.

Mounted config updates without a restart; env vars do not. That distinction is a common exam
question in its own right.
