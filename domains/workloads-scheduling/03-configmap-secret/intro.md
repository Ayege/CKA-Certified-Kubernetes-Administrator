## 03 — ConfigMap & Secret

ConfigMaps hold non-sensitive configuration; Secrets hold credentials. Both keep settings out of
the container image, so the same image runs in every environment. A Pod can consume them in two
ways, and the exam asks for both:

- **Environment variables** (`envFrom` or `env.valueFrom`): values are read once, when the container
  starts. Changing the ConfigMap later has no effect until the Pod is recreated.
- **Mounted files** (`volumes` + `volumeMounts`): each key becomes a file, and the files are updated
  in place (after a short delay) when the ConfigMap changes.

Secret values are base64-encoded in `data:` and plain text in `stringData:`. `kubectl create secret
generic` does the encoding for you; hand-written YAML under `data:` does not.

**What you will do**

1. Create a ConfigMap and a Secret from literal values.
2. Run a Pod that reads both as environment variables and mounts the ConfigMap as files.

The terminal waits until setup finishes. Namespace `exercise-03` is pre-created.
