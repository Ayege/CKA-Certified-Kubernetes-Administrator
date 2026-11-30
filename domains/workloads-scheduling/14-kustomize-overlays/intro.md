## 14 — Kustomize Overlays

Kustomize is built into `kubectl` — `-k` instead of `-f`. No extra binary needed.

The mental model: a **base** holds plain manifests, an **overlay** references the base and layers
changes on top. Overlays do not copy the base; they patch it.

Work in `/root/kustomize-lab`. Preview before you apply, always:

```plain
k kustomize overlays/staging
```{{copy}}
