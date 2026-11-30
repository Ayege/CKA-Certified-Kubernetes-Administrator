## Task

1. Create a second deployment `background-app` in `exercise-24` — 1 replica, `busybox:1.36`,
   `sleep 3600`, with **no** priority class at all
2. Confirm both are Running
3. Confirm `critical-app`'s pod has a strictly higher `.spec.priority` than `background-app`'s

<details><summary>Hint</summary>

A pod with no class and no `globalDefault` resolves to priority `0`. That is the comparison the
scheduler makes.

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-24 create deployment background-app --image=busybox:1.36 -- sleep 3600
k -n exercise-24 rollout status deploy/background-app
k -n exercise-24 get pods -o custom-columns=NAME:.metadata.name,PRIO:.spec.priority,CLASS:.spec.priorityClassName
```{{exec}}

</details>
