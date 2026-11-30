## Task

1. PriorityClass `high-priority` — value `1000`, `preemptionPolicy: PreemptLowerPriority`
2. PriorityClass `low-priority` — value `10`, `preemptionPolicy: Never`
3. Pod `critical-app` — `nginx:1.28`, `priorityClassName: high-priority`
4. Pod `background-job` — `busybox:1.37`, `sleep 3600`, `priorityClassName: low-priority`

Both should be Running. Check the resolved `.spec.priority` on each — the scheduler writes the
numeric value in for you.

<details><summary>Solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata: {name: high-priority}
value: 1000
preemptionPolicy: PreemptLowerPriority
globalDefault: false
---
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata: {name: low-priority}
value: 10
preemptionPolicy: Never
globalDefault: false
EOF

k run critical-app --image=nginx:1.28 --overrides='{"spec":{"priorityClassName":"high-priority"}}'
k run background-job --image=busybox:1.37 --overrides='{"spec":{"priorityClassName":"low-priority"}}' --command -- sleep 3600
k get pods -o custom-columns=NAME:.metadata.name,PRIORITY:.spec.priority,CLASS:.spec.priorityClassName
```{{exec}}

</details>
