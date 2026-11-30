## Task

In namespace `exercise-24`:

1. PriorityClass `high-priority` — value `999999`, description `"Critical workload"`
2. Deployment `critical-app` — 1 replica, `busybox:1.36`, command `sleep 3600`, and
   **no `priorityClassName` initially**
3. Use `kubectl patch` to add `priorityClassName: high-priority` to the deployment
4. Confirm the new pod resolved to `.spec.priority: 999999`

<details><summary>Hint</summary>

```plain
k -n exercise-24 patch deploy critical-app -p '{"spec":{"template":{"spec":{"priorityClassName":"high-priority"}}}}'
```{{copy}}

Then confirm the pod, not just the deployment:

```plain
k -n exercise-24 get pods -o custom-columns=NAME:.metadata.name,PRIO:.spec.priority
```{{copy}}

</details>

<details><summary>Solution</summary>

```plain
k create ns exercise-24
cat <<'EOF' | k apply -f -
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata: {name: high-priority}
value: 999999
description: "Critical workload"
globalDefault: false
EOF

k -n exercise-24 create deployment critical-app --image=busybox:1.36 -- sleep 3600
k -n exercise-24 patch deploy critical-app \
  -p '{"spec":{"template":{"spec":{"priorityClassName":"high-priority"}}}}'
k -n exercise-24 rollout status deploy/critical-app
```{{exec}}

</details>
