## Task

The cluster runs both critical services and throwaway batch work. Define two priority tiers and run
one pod in each.

PriorityClasses are cluster-scoped. Create the pods in the **`default`** namespace.

1. PriorityClass `high-priority`: `value: 1000`, `preemptionPolicy: PreemptLowerPriority`
2. PriorityClass `low-priority`: `value: 10`, `preemptionPolicy: Never`
3. Pod `critical-app`: image `nginx:1.28`, `priorityClassName: high-priority`
4. Pod `background-job`: image `busybox:1.37`, command `sleep 3600`, `priorityClassName: low-priority`

Both pods should be Running. Then look at the resolved `.spec.priority` on each pod. Admission
fills in the number from the class.

<details><summary>What the checker verifies</summary>

- `high-priority` exists with value `1000` and `preemptionPolicy: PreemptLowerPriority`
- `low-priority` exists with value `10` and `preemptionPolicy: Never`
- `critical-app` uses `high-priority`, resolved to priority `1000`, and is `Running`
- `background-job` uses `low-priority` and resolved to priority `10`

</details>

<details><summary>Hint</summary>

- `k create priorityclass NAME --value=1000 --preemption-policy=Never` creates a class.
- `k run` has no `--priority-class` flag. Generate the YAML with `$do` and add
  `priorityClassName` under `spec:`, or pass `--overrides`.
- Docs: [Pod Priority and Preemption](https://kubernetes.io/docs/concepts/scheduling-eviction/pod-priority-preemption/),
  see [PriorityClass](https://kubernetes.io/docs/concepts/scheduling-eviction/pod-priority-preemption/#priorityclass)
  and [Non-preempting PriorityClass](https://kubernetes.io/docs/concepts/scheduling-eviction/pod-priority-preemption/#non-preempting-priority-class).

</details>

<details><summary>Solution</summary>

```plain
k create priorityclass high-priority --value=1000 --preemption-policy=PreemptLowerPriority
k create priorityclass low-priority  --value=10   --preemption-policy=Never

k run critical-app --image=nginx:1.28 --overrides='{"spec":{"priorityClassName":"high-priority"}}'
k run background-job --image=busybox:1.37 --overrides='{"spec":{"priorityClassName":"low-priority"}}' --command -- sleep 3600
k wait --for=condition=Ready pod/critical-app pod/background-job --timeout=90s
k get pods -o custom-columns=NAME:.metadata.name,PRIORITY:.spec.priority,CLASS:.spec.priorityClassName
```{{exec}}

**Why this works**

- `k create priorityclass` writes a `scheduling.k8s.io/v1` PriorityClass. Since it is
  cluster-scoped, it takes no `-n`.
- `--overrides` merges a JSON fragment into the pod `k run` generates. It is the quickest way to set
  a field `k run` has no flag for.
- At admission, the Priority plugin looks up the class and writes its `value` into `.spec.priority`.
  That number, not the name, is what the scheduler compares.
- `preemptionPolicy: Never` only affects the pod's own behaviour: it waits rather than evicting.
  It can still **be** evicted by a pod with a higher priority.
- `--command -- sleep 3600` keeps busybox alive. Without a long-running command it exits
  immediately and the pod shows `Completed`.

**Common mistakes**

- Creating the pod before the class: the pod is rejected with
  `no PriorityClass with name high-priority was found`.
- Misspelling `priorityClassName` in `--overrides`: it is silently dropped and the pod runs at priority 0.
- Trying to change a running pod's `priorityClassName`: priority can't be changed after creation,
  so delete and recreate the pod.
- Running busybox without `sleep`: the pod ends up `Completed` rather than Running.

**Check it yourself**

```plain
k get priorityclass high-priority low-priority
k get pods critical-app background-job -o custom-columns=NAME:.metadata.name,PRIORITY:.spec.priority,STATUS:.status.phase
```{{exec}}

</details>
