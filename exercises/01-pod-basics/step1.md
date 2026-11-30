## Task

You are deploying the first web server for a new team. It needs labels so other objects can select
it, and it must declare how much CPU and memory it needs so the scheduler can place it correctly.

Namespace `exercise-01` already exists. In it, create:

1. A Pod named `web` running image `nginx:1.27`
2. Labels `app=web` and `tier=frontend`
3. Resource **requests**: memory `64Mi`, CPU `100m`
4. Resource **limits**: memory `128Mi`, CPU `250m`

The pod must reach `Running`. The grader checks the exact namespace: a perfect pod in `default`
scores zero.

<details><summary>What the checker verifies</summary>

- Namespace `exercise-01` exists
- Pod `web` exists in `exercise-01` and is `Running`
- Its first container uses image `nginx:1.27`
- Labels `app=web` and `tier=frontend` are set
- `requests.memory=64Mi`, `requests.cpu=100m`, `limits.memory=128Mi`, `limits.cpu=250m` (exact values)

</details>

<details><summary>Hint</summary>

Let `kubectl run` write the skeleton, then add the `resources:` block by hand:

```plain
k run web -n exercise-01 --image=nginx:1.27 --labels=app=web,tier=frontend $do > pod.yaml
```{{copy}}

Field path: `k explain pod.spec.containers.resources`. Docs:
[Resource Management for Pods and Containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/#requests-and-limits).

</details>

<details><summary>Solution</summary>

```plain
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

**Why this works**

- `metadata.namespace` pins the Pod to `exercise-01` even if your current context points elsewhere.
- `requests` is what the scheduler reserves on a node. `limits` is the ceiling the kubelet enforces:
  go over the memory limit and the container is OOM-killed; go over the CPU limit and it is throttled.
- `100m` means 100 millicores (a tenth of a CPU). `Mi` is mebibytes; `M` is megabytes, a different
  value that the grader would reject.
- `resources` sits under each container, not under `spec`, because each container is sized
  separately.

**Common mistakes**

- Forgetting `-n exercise-01` or `namespace:`: the pod lands in `default` and the checker reports
  "pod not found".
- Writing `64M` or `0.1` instead of `64Mi` and `100m`: Kubernetes accepts them, but they are stored
  differently and the exact-value checks fail.
- Putting `resources:` at the same indent as `containers:`: apply fails with
  `unknown field "spec.resources"`.
- Looking for a `kubectl run --requests` flag: it was removed, so the command errors out.

**Check it yourself**

```plain
k -n exercise-01 get pod web --show-labels
k -n exercise-01 get pod web -o jsonpath='{.spec.containers[0].resources}{"\n"}'
```{{exec}}

</details>
