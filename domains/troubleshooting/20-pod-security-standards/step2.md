## Task

Now prove that the three namespaces behave differently. All three of these must be true when you
press Check:

1. A **privileged** pod named `bad-pod` (`nginx:1.27`, `securityContext.privileged: true`) was
   submitted to `exercise-20` and **rejected**, so no pod `bad-pod` exists there.
2. A compliant pod named `good-pod`, image `nginxinc/nginx-unprivileged:1.27`, with pod-level
   `securityContext.runAsNonRoot: true`, **is Running** in `exercise-20-baseline`.
3. A **privileged** pod named `audit-pod` (`nginx:1.27`, `privileged: true`) **is Running** in
   `exercise-20-audit`. Audit and warn modes report violations but never block.

<details><summary>What the checker verifies</summary>

- No pod `bad-pod` exists in `exercise-20`
- A server-side dry run of a new privileged pod in `exercise-20` is actively rejected, which proves
  the enforce label works rather than you simply never creating the pod
- `good-pod` in `exercise-20-baseline` is `Running` and sets `spec.securityContext.runAsNonRoot: true`
- `audit-pod` in `exercise-20-audit` exists, is `Running`, and really has `privileged: true` on its
  first container

</details>

<details><summary>Hint</summary>

- Generate pod YAML with `k run NAME --image=... $do`, then add `securityContext`. `privileged`
  goes on the **container**, and `runAsNonRoot` can go on the **pod** spec.
- Read the rejection message for `bad-pod` carefully. It lists every `restricted` rule the pod
  breaks at once.
- The stock `nginx` image starts as root, so with `runAsNonRoot` it won't start. Use an image built
  to run as a non-root user.
- Docs: [Pod Security Standards](https://kubernetes.io/docs/concepts/security/pod-security-standards/)
  and [Configure a Security Context for a Pod or Container](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/).

</details>

<details><summary>Solution</summary>

First the privileged pod in the restricted namespace. It is meant to fail, so read the error:

```plain
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: Pod
metadata: {name: bad-pod, namespace: exercise-20}
spec:
  containers:
  - name: c
    image: nginx:1.27
    securityContext: {privileged: true}
EOF
```{{exec}}

Then a compliant pod in the baseline namespace:

```plain
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: Pod
metadata: {name: good-pod, namespace: exercise-20-baseline}
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 101
  containers:
  - name: c
    image: nginxinc/nginx-unprivileged:1.27
EOF
```{{exec}}

And the privileged pod in the audit namespace. You will see a warning, but the pod is admitted:

```plain
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: Pod
metadata: {name: audit-pod, namespace: exercise-20-audit}
spec:
  containers:
  - name: c
    image: nginx:1.27
    securityContext: {privileged: true}
EOF
```{{exec}}

**Why this works**

- In `exercise-20`, `enforce=restricted` makes the API server refuse `bad-pod` before it is stored,
  with `Error from server (Forbidden): ... violates PodSecurity "restricted:latest"`.
- `baseline` forbids `privileged: true` and host namespaces but does not require non-root, so
  `good-pod` would be admitted even without `runAsNonRoot`. The task asks for it anyway because it
  is good practice and the checker looks for it.
- `nginxinc/nginx-unprivileged` runs as UID 101 and listens on 8080, so it actually starts under
  `runAsNonRoot`. Stock `nginx` runs as root, so with `runAsNonRoot` the kubelet refuses to start
  it, and as UID 101 it fails to write its cache directories.
- In `exercise-20-audit` there is no enforce label, so the pod is admitted. The `warn` label makes
  `kubectl` print the violations, and the `audit` label writes them to the audit log.

**Common mistakes**

- Putting `privileged: true` at the pod level: it is a container-level field and the API rejects
  the pod with an unknown-field error.
- Using stock `nginx:1.27` for `good-pod`: you get `CreateContainerConfigError` ("container has
  runAsNonRoot and image will run as root") or a crash loop.
- Thinking `bad-pod` must exist to be "rejected": the check passes precisely because it does not exist.
- Creating `audit-pod` before removing a stray `enforce` label: it is rejected, so fix the labels first.

**Check it yourself**

```plain
k -n exercise-20 get pods
k -n exercise-20-baseline get pod good-pod
k -n exercise-20-audit get pod audit-pod -o jsonpath='{.spec.containers[0].securityContext}{"\n"}'
```{{exec}}

</details>
