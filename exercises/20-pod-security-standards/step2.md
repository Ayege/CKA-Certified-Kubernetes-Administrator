## Task

Now demonstrate the difference. All three of these must be true when you press Check:

1. A **privileged** pod named `bad-pod` in `exercise-20` was **rejected** — nothing exists there
2. A compliant pod named `good-pod` (`nginx:1.27`, `runAsNonRoot: true`) **is Running** in
   `exercise-20-baseline`
3. A **privileged** pod named `audit-pod` **is Running** in `exercise-20-audit` — audit mode logs
   but never blocks

<details><summary>Hint</summary>

Read the rejection message from step 1 carefully. It lists every `restricted` rule you violated at
once, which is the fastest way to learn what `restricted` actually requires.

</details>

<details><summary>Solution</summary>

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

That is rejected — read the error. Now the baseline namespace:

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
    image: nginx:1.27
EOF
```{{exec}}

And audit mode, which warns but admits:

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

</details>
