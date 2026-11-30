## 02 — Multi-Container Pod

Since 1.29, a **native sidecar** is an `initContainer` with `restartPolicy: Always`. It starts
before the main containers and keeps running alongside them. That is the modern answer, and it is
what the exam expects when a question says "sidecar".

The old pattern — a second entry under `spec.containers` — still works but has no ordering
guarantee. Know the difference.
