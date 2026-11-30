## Task

Your team wants a stock nginx deployed from a public chart instead of hand-written YAML, and wants
to be able to change it later without editing manifests. Namespace `exercise-13` already exists.

1. Install the chart `bitnami/nginx` as a release named `web` in namespace `exercise-13`, setting
   the value `replicaCount=2`
2. Confirm the release status is `deployed` and 2 pods are running
3. Upgrade release `web` to `replicaCount=3`
4. Check the release history: it should show 2 revisions (install + upgrade)

<details><summary>What the checker verifies</summary>

- `helm` is installed and namespace `exercise-13` exists
- Exactly one release named `web` exists in `exercise-13`
- Its status is `deployed`
- It is at revision 2 or higher
- `helm get values web` shows `replicaCount: 3`
- `helm history web` has at least 2 entries
- The Deployment(s) in `exercise-13` have 3 available pods in total

</details>

<details><summary>Hint</summary>

Start with `helm repo list` and `helm search repo nginx` to confirm the chart name. `helm install -h`
shows the syntax: release name first, then chart. Values are passed with `--set key=value`, and the
namespace with `-n`. `helm upgrade` takes the same arguments as `install`.
Docs: [Using Helm](https://helm.sh/docs/intro/using_helm/), [helm install](https://helm.sh/docs/helm/helm_install/),
[helm upgrade](https://helm.sh/docs/helm/helm_upgrade/). In the exam, `helm <command> -h` is often faster.

</details>

<details><summary>Solution</summary>

```plain
helm repo list
helm install web bitnami/nginx -n exercise-13 --set replicaCount=2
helm list -n exercise-13
k -n exercise-13 get pods
helm upgrade web bitnami/nginx -n exercise-13 --set replicaCount=3
helm history web -n exercise-13
```{{exec}}

**Why this works**

- `helm install <release> <chart>`: the first argument is the name *you* choose (`web`), the second
  is `<repo>/<chart>`. The `bitnami` repo was added during setup. If `helm repo list` does not show it, run
  `helm repo add bitnami https://charts.bitnami.com/bitnami && helm repo update` first.
- `--set replicaCount=2` overrides one key from the chart's `values.yaml`. See every available key
  with `helm show values bitnami/nginx | less`.
- `-n exercise-13` makes this a namespaced release. Helm stores release state as Secrets in that
  namespace, so `helm list` without `-n` will not show it.
- The namespace already exists, so `--create-namespace` is not needed. Adding it is harmless, and on
  the exam it saves a step when the namespace does not exist yet.
- `helm upgrade` renders the chart again with the new values and creates revision 2.

**Common mistakes**

- Swapping the arguments (`helm install bitnami/nginx web`): Helm complains or generates a name.
- Forgetting `-n` on `helm list`/`history`: you get `Error: release: not found` and think the
  install failed.
- Upgrading without repeating the values you care about. `--set` on upgrade replaces the previous
  user-supplied values unless you add `--reuse-values`. This is harmless here because you set the
  only value again, but it bites when there are several.
- Checking too early: pods take 30–60s to pull the image, so `0/1 Running` is normal at first.

**Check it yourself**

```plain
helm list -n exercise-13
helm get values web -n exercise-13
helm history web -n exercise-13
k -n exercise-13 get deploy,pods
```{{exec}}

</details>
