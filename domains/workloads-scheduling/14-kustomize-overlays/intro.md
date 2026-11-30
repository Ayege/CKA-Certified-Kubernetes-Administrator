## 14 — Kustomize Overlays

Kustomize is built into `kubectl`: use `-k <dir>` instead of `-f <file>`. No extra binary is needed.

The mental model: a **base** holds plain, environment-neutral manifests, and an **overlay** points at
the base and layers changes on top (namespace, replica count, labels, image tags, patches). Overlays
never copy the base. They transform it at render time, so one base can serve dev, staging and prod.
On the exam this shows up as "deploy the staging variant" or "change the image in the overlay only".

**What you will do**

1. Build a base (Deployment + Service) and a `staging` overlay under `/root/kustomize-lab`, then
   apply the overlay into `exercise-14`

Always preview before you apply. Rendering costs two seconds and shows you exactly what will be
created:

```plain
k kustomize /root/kustomize-lab/overlays/staging
```{{copy}}

The terminal waits until setup has finished. Setup creates the empty directory `/root/kustomize-lab`
and namespace `exercise-14`.
