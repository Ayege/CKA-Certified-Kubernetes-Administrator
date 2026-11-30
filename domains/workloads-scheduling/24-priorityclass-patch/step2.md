## Task

Add an ordinary workload next to the critical one and confirm the scheduler would favour the
critical one.

In namespace `exercise-24`:

1. Deployment `background-app`: `1` replica, image `busybox:1.36`, command `sleep 3600`, with
   **no** priority class at all
2. Confirm both `critical-app` and `background-app` are Running
3. Confirm the `critical-app` pod has a strictly higher `.spec.priority` than the `background-app` pod

<details><summary>What the checker verifies</summary>

- `background-app` has 1 available replica and a Running pod
- A Running `critical-app` pod still exists
- The `background-app` pod has **no** `priorityClassName`
- The `background-app` pod resolved to priority `0`
- The `critical-app` pod's priority is greater than `background-app`'s

</details>

<details><summary>Hint</summary>

- Same `k create deployment ... -- sleep 3600` as before, without the patch.
- Compare the pods with
  `k get pods -o custom-columns=NAME:.metadata.name,PRIO:.spec.priority`.
- A pod with no class gets the `globalDefault` class's value if one exists, otherwise `0`.
- Docs: [Pod Priority and Preemption](https://kubernetes.io/docs/concepts/scheduling-eviction/pod-priority-preemption/#pod-priority).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-24 create deployment background-app --image=busybox:1.36 -- sleep 3600
k -n exercise-24 rollout status deploy/background-app --timeout=90s
k -n exercise-24 get pods -o custom-columns=NAME:.metadata.name,PRIO:.spec.priority,CLASS:.spec.priorityClassName,STATUS:.status.phase
```{{exec}}

**Why this works**

- `background-app` names no class and there is no `globalDefault` PriorityClass in this cluster,
  so admission sets its priority to `0`.
- `critical-app` resolved to `999999` in step 1, and 999999 > 0. If the node ever fills up, the
  scheduler places `critical-app` first and can evict `background-app` to make room.
- The `CLASS` column is empty (`<none>`) for `background-app`, which is exactly what the checker wants.

**Common mistakes**

- Copying the patch from step 1 onto `background-app`: it ends up with a class and priority 999999,
  and the check fails.
- Creating a `globalDefault: true` class while experimenting: new pods without a class pick it up,
  so `background-app` is no longer `0`. Delete that class and recreate the pod.
- Comparing the Deployments instead of the pods: Deployments have no `.spec.priority`, only pods do.

**Check it yourself**

```plain
k -n exercise-24 get deploy
k get priorityclass
```{{exec}}

</details>
