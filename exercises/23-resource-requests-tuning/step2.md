## Task

Apply your numbers. Update Deployment `sized-app` in namespace `exercise-23` so that all 3
replicas run.

Constraints, so you can't just delete the requests:

1. The CPU request must be **at least `50m`** and **lower than the original**
2. A memory request must still be set, **at least `32Mi`**
3. Still `3` replicas

<details><summary>What the checker verifies</summary>

- Deployment `sized-app` still has `3` replicas
- A CPU request is still set, it is at least `50m`, and it is lower than the original request setup used
- A memory request is still set
- All 3 replicas are available (it waits up to about 90s)
- No pods are left in `Pending` in `exercise-23`

</details>

<details><summary>Hint</summary>

- `k set resources deploy NAME --requests=cpu=...,memory=...` changes requests without opening an editor.
- Check the original first: `k -n exercise-23 get deploy sized-app -o jsonpath='{.spec.template.spec.containers[0].resources}'`.
- Pending pods are not resized in place. The Deployment rolls out new pods with the new spec.
- Docs: [Resource Management for Pods and Containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/)
  and [Assign CPU Resources to Containers and Pods](https://kubernetes.io/docs/tasks/configure-pod-container/assign-cpu-resource/).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-23 get deploy sized-app -o jsonpath='{.spec.template.spec.containers[0].resources}{"\n"}'
k -n exercise-23 set resources deploy sized-app --requests=cpu=200m,memory=64Mi
k -n exercise-23 rollout status deploy/sized-app --timeout=120s
k -n exercise-23 get pods -o wide
```{{exec}}

**Why this works**

- The original request was about 60% of the cluster's **total** CPU per pod, so even one replica
  barely fits and three never can. Setup did that on purpose.
- `200m` × 3 = `600m`, which fits in the free capacity you measured in step 1. The scheduler can
  spread the replicas across both nodes.
- `memory=64Mi` is a realistic request for nginx and replaces the original `512Mi`.
- Changing anything under `spec.template` triggers a rollout: a new ReplicaSet with the new
  requests is created, and the old Pending pods are removed.
- `-o wide` shows which node each replica landed on.

**Common mistakes**

- Removing the requests entirely (`--requests=cpu=0` or deleting the block): pods schedule, but the
  checker fails it. Pods without requests also get no scheduling guarantees.
- Changing **limits** instead of requests: scheduling ignores limits, so the pods stay Pending.
- Scaling down to 1 replica to "make it fit": that fails the replica check.
- Picking a value bigger than the free capacity: some replicas stay Pending with `Insufficient cpu`.

**Check it yourself**

```plain
k -n exercise-23 get deploy sized-app
k -n exercise-23 get pods --field-selector=status.phase=Pending
k describe nodes | grep -A8 "Allocated resources"
```{{exec}}

</details>
