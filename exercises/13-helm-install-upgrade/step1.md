## Task

1. Namespace `exercise-13`
2. Install the `bitnami/nginx` chart as release `web` in that namespace with `replicaCount=2`
3. Confirm the release is `deployed` and 2 pods are running
4. Upgrade the release to `replicaCount=3`
5. Check the history — there should be 2 revisions

<details><summary>Hint</summary>

```plain
helm repo list
helm search repo nginx
helm install -h | head -30
```{{copy}}

`--create-namespace` saves you a step. `--set replicaCount=2` passes a value.

</details>

<details><summary>Solution</summary>

```plain
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update
helm install web bitnami/nginx -n exercise-13 --create-namespace --set replicaCount=2
helm list -n exercise-13
k -n exercise-13 get pods
helm upgrade web bitnami/nginx -n exercise-13 --set replicaCount=3
helm history web -n exercise-13
```{{exec}}

</details>
