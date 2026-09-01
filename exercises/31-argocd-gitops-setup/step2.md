## Task

Create an Argo CD `Application` named `guestbook` in the `argocd` namespace that:

- sources `https://github.com/argoproj/argocd-example-apps.git`, path `guestbook`,
  targetRevision `HEAD`
- deploys to the in-cluster destination (`https://kubernetes.default.svc`), namespace `guestbook`
- uses project `default`
- has automated sync with `prune: true` and `selfHeal: true`
- creates the destination namespace automatically

Save the manifest to `/root/guestbook-app.yaml` before applying it — that file is graded too.

<details><summary>Hint</summary>

`syncPolicy.automated` takes `prune` and `selfHeal`. Namespace creation is a sync option:
`syncOptions: ["CreateNamespace=true"]`.

</details>

<details><summary>Solution</summary>

```plain
cat > /root/guestbook-app.yaml <<'EOF'
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: guestbook
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/argoproj/argocd-example-apps.git
    targetRevision: HEAD
    path: guestbook
  destination:
    server: https://kubernetes.default.svc
    namespace: guestbook
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
    - CreateNamespace=true
EOF
k apply -f /root/guestbook-app.yaml
k -n argocd get application guestbook -o wide
```{{exec}}

</details>
