## Task

`node01` needs a kernel patch. Take it out of service safely while Deployment `resilient` (in
namespace `default`) keeps serving. Run everything on **controlplane**.

1. Mark `node01` unschedulable **without evicting anything yet**, and confirm `k get nodes` shows
   `Ready,SchedulingDisabled`.
2. Drain `node01`. Ignore DaemonSet-managed pods, and allow pods using `emptyDir` volumes to be
   evicted (their data is lost).
3. Confirm no evictable workload pods remain on `node01`, and that `resilient` still has `3`
   available replicas.

<details><summary>What the checker verifies</summary>

- `node01` has `spec.unschedulable: true`
- `node01` carries the `node.kubernetes.io/unschedulable` taint
- No pods remain on `node01` except DaemonSet pods and static/mirror pods (owned by the Node)
- Deployment `default/resilient` has exactly `3` available replicas

</details>

<details><summary>Hint</summary>

Two commands: one to cordon, one to drain. Drain refuses to proceed while DaemonSet pods or
`emptyDir` volumes are present unless you pass the flags that acknowledge them. Run it without
flags once and read the error, which names the flag it wants. `k drain --help` lists them all.

Docs: [Safely Drain a Node](https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/).

</details>

<details><summary>Solution</summary>

```plain
k cordon node01
k get nodes
k drain node01 --ignore-daemonsets --delete-emptydir-data --force
k get pods -o wide
k get deploy resilient
```{{exec}}

**Why this works**

- `cordon` sets `spec.unschedulable: true`, and the node controller adds the
  `node.kubernetes.io/unschedulable:NoSchedule` taint. Existing pods keep running.
- `drain` cordons (a no-op here), then **evicts** each pod through the Eviction API, which respects
  PodDisruptionBudgets. The ReplicaSet behind `resilient` immediately recreates the evicted
  replicas on `controlplane`, so availability returns to 3.
- `--ignore-daemonsets`: DaemonSet pods (CNI agent, kube-proxy) would just be recreated on the same
  node, so drain skips them instead of failing.
- `--delete-emptydir-data`: tells drain you accept losing `emptyDir` scratch data.
- `--force`: also deletes bare pods that no controller manages. Those are gone for good, so drain
  wants explicit permission.

**Common mistakes**

- Using only `cordon`. The node shows `SchedulingDisabled`, but the old pods are still on it, so the
  "no evictable pods remain" check fails.
- Draining without `--ignore-daemonsets`. Drain aborts with
  `cannot delete DaemonSet-managed Pods` and evicts nothing.
- Pressing Check before the replacement pods are Running. Give `k get deploy resilient` a few
  seconds to show `3/3`.

**Check it yourself**

```plain
k get nodes
k get pods -A -o wide --field-selector spec.nodeName=node01
k get deploy resilient
```{{exec}}

</details>
