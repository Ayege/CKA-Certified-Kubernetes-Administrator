## Task

Maintenance is done. Put `node01` back into service and prove it takes work again. Run everything
on **controlplane**.

1. Make `node01` schedulable again.
2. Scale Deployment `resilient` (namespace `default`) to `6` replicas.
3. Confirm at least one `resilient-*` pod is running on `node01`.

<details><summary>What the checker verifies</summary>

- `node01` no longer has `spec.unschedulable` set
- Deployment `resilient` asks for `6` replicas, and all `6` are available (it waits about a minute)
- At least one pod whose name starts with `resilient-` is scheduled on `node01`

</details>

<details><summary>Hint</summary>

The opposite of `cordon` is a single command. Uncordoning **does not move existing pods back**.
Only newly created pods use the node again, which is why you scale up.

Docs: [Safely Drain a Node](https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/),
[Running Multiple Instances of Your App](https://kubernetes.io/docs/tutorials/kubernetes-basics/scale/scale-intro/).

</details>

<details><summary>Solution</summary>

```plain
k uncordon node01
k scale deploy resilient --replicas=6
k rollout status deploy/resilient
k get pods -o wide
```{{exec}}

**Why this works**

- `uncordon` clears `spec.unschedulable`, which also removes the unschedulable taint.
- The 3 existing replicas stay on `controlplane`, because Kubernetes never rebalances running pods
  on its own. The 3 new replicas are scheduled fresh, and the scheduler's spreading preference
  puts them on the emptier node, `node01`.

**Common mistakes**

- Expecting pods to drift back after uncordon. They don't, so "at least one pod on node01" only
  passes once you create new ones.
- Forgetting to uncordon at all. The new replicas all land on `controlplane` and the last check
  fails.
- Using `k edit` to change replicas and mistyping. `k scale` is faster and safer under time pressure.

**Check it yourself**

```plain
k get nodes
k get pods -o wide --field-selector spec.nodeName=node01
```{{exec}}

</details>
