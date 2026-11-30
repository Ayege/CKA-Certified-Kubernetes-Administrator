## Task

Before changing anything, measure. Work out how much CPU the cluster can actually give these pods
and write down your numbers.

Namespace `exercise-23` and Deployment `sized-app` already exist.

1. Find the total **allocatable** CPU across the schedulable nodes, and how much is already requested.
2. Work out a per-pod CPU request that lets all 3 replicas schedule.
3. Record your findings in a ConfigMap `capacity-report` in namespace `exercise-23`, with exactly
   these keys:
   - `node-allocatable-cpu`: total allocatable CPU across schedulable nodes, in millicores, digits
     only (e.g. `4000`)
   - `per-pod-cpu`: your chosen per-pod CPU request in millicores, digits only (e.g. `200`)

`per-pod-cpu` must be at least `50`, and 3 of them must fit in what is free.

<details><summary>What the checker verifies</summary>

- ConfigMap `capacity-report` exists in `exercise-23`
- Both keys are present and numeric
- `node-allocatable-cpu` is within about 20% of the real total allocatable CPU of the schedulable nodes
- `per-pod-cpu` is at least `50`
- 3 × `per-pod-cpu` is no more than 70% of total allocatable, leaving room for what the control
  plane already requests

</details>

<details><summary>Hint</summary>

- `k describe node` has an **Allocatable** block and an **Allocated resources** block, which shows
  requests as a percentage of allocatable.
- `k get nodes -o custom-columns=NAME:.metadata.name,CPU:.status.allocatable.cpu` lists allocatable
  CPU per node. `2` and `2000m` are the same amount.
- `k create configmap NAME --from-literal=key=value` builds the ConfigMap in one command.
- Docs: [Resource Management for Pods and Containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/),
  see [Resource units in Kubernetes](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/#resource-units-in-kubernetes).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-23 describe pod | grep -m1 -A3 "Events:"
k get nodes -o custom-columns=NAME:.metadata.name,CPU:.status.allocatable.cpu
k describe nodes | grep -A8 "Allocated resources"

ALLOC=$(k get nodes -o json | jq '[.items[] | select((.spec.unschedulable // false) | not)
  | .status.allocatable.cpu | if test("m$") then (rtrimstr("m")|tonumber) else (tonumber*1000) end] | add')
echo "total allocatable: ${ALLOC}m"

k -n exercise-23 create configmap capacity-report \
  --from-literal=node-allocatable-cpu=$ALLOC \
  --from-literal=per-pod-cpu=200
```{{exec}}

**Why this works**

- The Pending pods' events say `Insufficient cpu`: each replica requests more CPU than any node has
  unrequested. That makes it a capacity problem, not a placement problem.
- **Allocatable** is node capacity minus what is reserved for the OS and the kubelet. It is the
  number the scheduler works from.
- The jq sums allocatable CPU over schedulable nodes and converts whole cores (`2`) to millicores (`2000`).
- `200m` × 3 = `600m`. That fits comfortably in what is free after the control plane's existing
  requests (look at the percentages in "Allocated resources"). On a typical 2-node lab cluster
  `200` is safe. If your total is small, pick a lower value, but not below `50`.

**Common mistakes**

- Writing `4` instead of `4000`, or `200m` instead of `200`: the checker strips non-digits, so `4`
  is read as 4 millicores and fails.
- Reporting a single node's allocatable when the task asks for the total across schedulable nodes.
- Choosing `per-pod-cpu` as allocatable ÷ 3: that ignores what kube-system already requests, so the
  pods still won't fit.
- Using `k top nodes`: that is actual usage, which the scheduler ignores.

**Check it yourself**

```plain
k -n exercise-23 get cm capacity-report -o yaml | grep -A3 "^data"
```{{exec}}

</details>
