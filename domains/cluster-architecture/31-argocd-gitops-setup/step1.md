## Task

Your team is adopting GitOps. Install Argo CD so you can manage applications from Git.

1. Create namespace `argocd` (it does not exist yet).
2. Install Argo CD into `argocd` from the stable install manifest:
   `https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml`
3. Wait until the `argocd-server` and `argocd-repo-server` deployments in `argocd` are available.
4. Confirm the `applications.argoproj.io` CRD exists.

<details><summary>What the checker verifies</summary>

- Namespace `argocd` exists.
- CRD `applications.argoproj.io` is installed.
- CRD `appprojects.argoproj.io` is installed.
- Deployment `argocd-server` has at least 1 available replica (it waits up to about 3 minutes).
- Deployment `argocd-repo-server` has at least 1 available replica.
- StatefulSet `argocd-application-controller` exists.
- At least 4 pods in `argocd` are `Running`.

</details>

<details><summary>Hint</summary>

- `k create namespace argocd`, then `k apply -n argocd --server-side -f <url>`.
- The manifest has no namespace set on its namespaced objects, so `-n argocd` decides where they go.
- `k -n argocd rollout status deploy/<name>` blocks until a deployment is available. Pulling all the
  images takes a few minutes.
- Docs: [Argo CD — Getting Started](https://argo-cd.readthedocs.io/en/stable/getting_started/),
  [Server-Side Apply](https://kubernetes.io/docs/reference/using-api/server-side-apply/).

</details>

<details><summary>Solution</summary>

```plain
k create namespace argocd
k apply -n argocd --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
k -n argocd rollout status deploy/argocd-server --timeout=300s
k -n argocd rollout status deploy/argocd-repo-server --timeout=300s
k get crd | grep argoproj
```{{exec}}

**Why this works**

- The upstream manifest installs the CRDs (`Application`, `AppProject`, `ApplicationSet`), the RBAC
  rules, and the components: `argocd-server` (API/UI), `argocd-repo-server` (clones Git and renders
  manifests), `argocd-application-controller` (a StatefulSet that compares and syncs), plus Redis
  and Dex.
- `--server-side` stores field ownership on the server instead of a `last-applied-configuration`
  annotation. Argo CD's CRDs are larger than the 256 KiB annotation limit, so plain client-side
  apply fails on them.
- `rollout status` waits for real availability, which is what the checker measures, rather than
  for the objects merely existing.

**Common mistakes**

- Leaving out `--server-side`: `The CustomResourceDefinition "applicationsets.argoproj.io" is
  invalid: metadata.annotations: Too long`. Some objects get created and others do not, which is
  confusing.
- Leaving out `-n argocd`. The namespaced objects land in `default`, and the RBAC in the manifest
  (which expects `argocd`) does not match.
- Pressing Check while images are still pulling. Wait for both `rollout status` commands to
  return first.

**Check it yourself**

```plain
k -n argocd get deploy,statefulset
k -n argocd get pods
```{{exec}}

</details>
