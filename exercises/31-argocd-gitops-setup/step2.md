## Task

Deploy the Argo CD guestbook example the GitOps way: declare it as an `Application` and let Argo CD
create the resources.

Create an Argo CD `Application` (`apiVersion: argoproj.io/v1alpha1`) named `guestbook` in namespace
`argocd` that:

1. uses project `default`
2. sources repo `https://github.com/argoproj/argocd-example-apps.git`, path `guestbook`,
   targetRevision `HEAD`
3. deploys to the in-cluster API server `https://kubernetes.default.svc`, namespace `guestbook`
4. has automated sync with `prune: true` and `selfHeal: true`
5. creates the destination namespace automatically (`guestbook` does not exist yet)

Save the manifest to `/root/guestbook-app.yaml` **before** applying it. The file is graded too.

<details><summary>What the checker verifies</summary>

- `/root/guestbook-app.yaml` exists.
- Application `argocd/guestbook` exists.
- `spec.project` is `default`.
- `spec.source.repoURL` contains `argocd-example-apps`.
- `spec.source.path` is `guestbook`.
- `spec.source.targetRevision` is `HEAD`.
- `spec.destination.server` is `https://kubernetes.default.svc`.
- `spec.destination.namespace` is `guestbook`.
- `spec.syncPolicy.automated.prune` is `true`.
- `spec.syncPolicy.automated.selfHeal` is `true`.
- `spec.syncPolicy.syncOptions` includes `CreateNamespace=true`.
- Info only: it waits up to about 2 minutes for sync status `Synced`. That needs access to
  github.com, so the spec above is what is graded.

</details>

<details><summary>Hint</summary>

- Structure: `spec.source` (`repoURL`, `path`, `targetRevision`), `spec.destination` (`server`,
  `namespace`), `spec.syncPolicy`.
- `syncPolicy.automated` takes `prune` and `selfHeal`. Namespace creation is a sync option:
  `syncOptions: ["CreateNamespace=true"]`.
- Write the file with `cat > /root/guestbook-app.yaml <<'EOF'`, then `k apply -f` it.
- Docs: [Declarative Setup — Applications](https://argo-cd.readthedocs.io/en/stable/operator-manual/declarative-setup/),
  [Automated Sync Policy](https://argo-cd.readthedocs.io/en/stable/user-guide/auto_sync/),
  [Sync Options](https://argo-cd.readthedocs.io/en/stable/user-guide/sync-options/).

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
k -n argocd get application guestbook
```{{exec}}

**Why this works**

- Application objects must live in the namespace Argo CD watches (`argocd`). The **destination**
  namespace is where the app's resources go, which is a separate thing.
- `project: default` uses the built-in AppProject, which allows any repo and any destination.
- `targetRevision: HEAD` tracks the repo's default branch. `path: guestbook` is the folder of plain
  manifests that the repo-server renders.
- `https://kubernetes.default.svc` is the in-cluster API server address, so it means "this cluster".
- `automated` syncs whenever Git changes. `prune: true` deletes live resources that were removed from
  Git. `selfHeal: true` reverts manual changes, such as a `kubectl scale`, back to what Git says.
- `CreateNamespace=true` lets Argo CD create `guestbook` before syncing into it. Without it, the
  first sync fails with `namespaces "guestbook" not found`.

**Common mistakes**

- Putting the Application in the `guestbook` or `default` namespace. Argo CD ignores it, and the
  checker cannot find `argocd/guestbook`.
- `automated: {}` with no `prune`/`selfHeal`. Argo CD syncs, but the checker sees `null` instead of
  `true`.
- Setting `CreateNamespace` under `automated` instead of under `syncOptions`.
- Applying the YAML straight from a heredoc and never saving `/root/guestbook-app.yaml`.

**Check it yourself**

```plain
k -n argocd get application guestbook -o jsonpath='{.status.sync.status} {.status.health.status}{"\n"}'
k -n guestbook get deploy,svc
```{{exec}}

Expect `Synced Healthy` once the repo has been cloned. That can take a minute, and needs github.com
access.

</details>
