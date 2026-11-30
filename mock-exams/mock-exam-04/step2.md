### Q2 — 5 points · Cluster Architecture

Prepare an Argo CD install with Helm. Argo CD's CRDs are already managed separately, so the
generated manifest must **not** contain them.

1. Add the official Argo CD Helm repository under the name `argocd`:
   `https://argoproj.github.io/argo-helm`
2. Create the namespace `argocd`
3. Generate a manifest with `helm template` from chart `argo-cd` **version `7.7.3`**, for namespace
   `argocd`
4. Configure the chart so it does not render its CRDs
5. Save the generated YAML to `/root/argo-helm.yaml`

You do not need to install the release.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
