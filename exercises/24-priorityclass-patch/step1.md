## Task

A Deployment is already running without a priority, and it turns out to be critical. Give it a
priority **in place** with `kubectl patch`, without deleting and recreating it.

Namespace `exercise-24` already exists. PriorityClasses are cluster-scoped.

1. PriorityClass `high-priority`: `value: 999999`, description `"Critical workload"`
2. Deployment `critical-app` in `exercise-24`: `1` replica, image `busybox:1.36`, command
   `sleep 3600`, and **no `priorityClassName`** at first
3. Use `kubectl patch` to add `priorityClassName: high-priority` to the Deployment's pod template
4. Confirm that the new **pod** resolved to `.spec.priority: 999999`

<details><summary>What the checker verifies</summary>

- PriorityClass `high-priority` exists with value `999999` and a description containing `Critical workload`
- Deployment `critical-app` exists in `exercise-24`
- `priorityClassName: high-priority` is set in the **pod template** (`spec.template.spec`)
- The container image is busybox
- The Deployment has 1 available replica (it waits up to about 80s)
- The Running `critical-app-*` pod has `.spec.priority` of `999999` and carries the class name

</details>

<details><summary>Hint</summary>

- `k create priorityclass NAME --value=... --description="..."` creates the class.
- `k create deployment NAME --image=... -- sleep 3600` passes a command to the container.
- `k explain deployment.spec.template.spec.priorityClassName` confirms the path. Build the patch
  JSON from that path, one object level per dot.
- Docs: [Update API Objects in Place Using kubectl patch](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/update-api-object-kubectl-patch/)
  and [Pod Priority and Preemption](https://kubernetes.io/docs/concepts/scheduling-eviction/pod-priority-preemption/#priorityclass).

</details>

<details><summary>Solution</summary>

```plain
k create priorityclass high-priority --value=999999 --description="Critical workload"

k -n exercise-24 create deployment critical-app --image=busybox:1.36 -- sleep 3600
k -n exercise-24 rollout status deploy/critical-app --timeout=90s

k -n exercise-24 patch deploy critical-app \
  -p '{"spec":{"template":{"spec":{"priorityClassName":"high-priority"}}}}'
k -n exercise-24 rollout status deploy/critical-app --timeout=90s
k -n exercise-24 get pods -o custom-columns=NAME:.metadata.name,PRIO:.spec.priority,CLASS:.spec.priorityClassName
```{{exec}}

**Why this works**

- The patch JSON mirrors the object's structure: `spec` → `template` → `spec` →
  `priorityClassName`. Strategic merge (the default) adds the field and leaves the rest of the
  template alone.
- A change under `spec.template` changes the pod template hash, so the Deployment creates a new
  ReplicaSet and replaces the pod. Priority is set only when a pod is **created**, so the new pod is
  what picks up 999999.
- `rollout status` waits for the replacement pod, so the custom-columns output shows the new pod,
  not the old one being terminated.
- `--description` is optional for a PriorityClass but graded here. It is plain text for humans.

**Common mistakes**

- Patching `{"spec":{"priorityClassName":...}}`: that is not a Deployment field, so the API rejects
  it or drops it, and no pod changes.
- Checking only the Deployment: the grader also checks that the **running pod** has priority
  999999, so wait for the rollout.
- Creating the Deployment with the class already set: it passes the final state, but you skip the
  `patch` skill this exercise is about.
- Running busybox without `sleep 3600`: the container exits, the pod crash-loops, and it never
  becomes available.

**Check it yourself**

```plain
k -n exercise-24 get deploy critical-app -o jsonpath='{.spec.template.spec.priorityClassName}{"\n"}'
k -n exercise-24 get pods -o custom-columns=NAME:.metadata.name,PRIO:.spec.priority,STATUS:.status.phase
```{{exec}}

</details>
