## 03 — ConfigMap & Secret

Two projection styles, and the exam asks for both:

- **`envFrom` / `env.valueFrom`** — values become environment variables, fixed at pod start.
- **`volumeMounts`** — values become files, and update in place when the ConfigMap changes.

Secrets are base64 in `data:`, plain text in `stringData:`. `kubectl create secret generic` handles
the encoding for you; hand-written YAML does not.
