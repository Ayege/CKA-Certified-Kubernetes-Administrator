## Task

1. Namespace `argocd`
2. Install Argo CD into it from the stable install manifest
3. Wait until the `argocd-server` and `argocd-repo-server` deployments are available
4. Confirm the `applications.argoproj.io` CRD exists

<details><summary>Hint</summary>

```plain
k create namespace argocd
k apply -n argocd --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
k -n argocd get pods -w
```{{copy}}

It takes a couple of minutes to pull all the images.

</details>

<details><summary>Solution</summary>

```plain
k create namespace argocd
k apply -n argocd --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
k -n argocd rollout status deploy/argocd-server --timeout=300s
k -n argocd rollout status deploy/argocd-repo-server --timeout=300s
k get crd | grep argoproj
```{{exec}}

</details>
