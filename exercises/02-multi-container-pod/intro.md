## 02 — Multi-Container Pod

Containers in the same Pod share a network namespace and can share volumes, which makes helpers
such as log shippers and proxies possible. Since Kubernetes 1.29, the proper way to run such a helper
is a **native sidecar**: an entry under `initContainers` with `restartPolicy: Always`. It starts
before the main containers, keeps running alongside them, and is stopped after them. When an exam
question says "sidecar", this is the answer it expects.

The old pattern, a second entry under `spec.containers`, still works but gives no start-up ordering:
the helper may start after the app and miss its first output.

**What you will do**

1. Build a Pod where the app writes a log file to a shared `emptyDir` volume and a native sidecar
   streams that file, then read the sidecar's logs.

The terminal waits until setup finishes. Namespace `exercise-02` is pre-created.
