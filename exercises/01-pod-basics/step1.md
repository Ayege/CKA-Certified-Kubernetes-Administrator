## Task

Namespace `exercise-01`, pod `web` inside it:

- image `nginx:1.27`
- labels `app=web`, `tier=frontend`
- requests: `64Mi` memory, `100m` CPU
- limits: `128Mi` memory, `250m` CPU

The grader checks the exact namespace. A perfect pod in `default` scores zero.

<details><summary>Hint</summary>

```plain
k run web -n exercise-01 --image=nginx:1.27 --labels=app=web,tier=frontend $do > pod.yaml
vim pod.yaml
```{{copy}}

Resources go under `spec.containers[0].resources`.

</details>

<details><summary>Solution</summary>

```plain
k create ns exercise-01
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: web
  namespace: exercise-01
  labels: {app: web, tier: frontend}
spec:
  containers:
  - name: web
    image: nginx:1.27
    resources:
      requests: {memory: "64Mi", cpu: "100m"}
      limits:   {memory: "128Mi", cpu: "250m"}
EOF
```{{exec}}

</details>
