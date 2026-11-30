## Task

Make preemption happen and watch it. The idea: fill the node with a big low-priority pod, then ask
for an equally big high-priority pod. Only one fits, so the scheduler has to evict the low-priority
one.

In the **`default`** namespace:

1. Pod `hog`, image `nginx:1.28`, `priorityClassName: low-priority`, with a **memory request** big
   enough that two copies cannot fit on the node (a bit more than half of the node's allocatable
   memory). Confirm it is Running.
2. Pod `vip`, image `nginx:1.28`, `priorityClassName: high-priority`, with the **same** memory request.
3. Watch the scheduler evict `hog` so that `vip` can run.

When you press Check, `vip` must be Running and `hog` must be gone or Pending.

<details><summary>What the checker verifies</summary>

- Pod `vip` exists and uses `high-priority`
- `vip` has a memory request
- `vip` is `Running` (it waits up to about 90s)
- `hog` has been deleted (preempted) or is `Pending`. If `hog` is still Running, no preemption happened.
- For information only: whether a `Preempted` event is visible

</details>

<details><summary>Hint</summary>

- Find the node's allocatable memory first:
  `k get node -o jsonpath='{.items[0].status.allocatable.memory}'`. It is usually in `Ki`.
- A fixed number like `4Gi` is risky: on a small node `hog` never fits, and on a big node both fit.
  Size the request from allocatable instead.
- Requests go under `spec.containers[].resources.requests.memory`.
- Docs: [Preemption](https://kubernetes.io/docs/concepts/scheduling-eviction/pod-priority-preemption/#preemption)
  and [Resource Management for Pods and Containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/).

</details>

<details><summary>Solution</summary>

```plain
ALLOC_KI=$(k get node -o jsonpath='{.items[0].status.allocatable.memory}' | sed 's/Ki$//')
MEM="$(( ALLOC_KI * 55 / 100 / 1024 ))Mi"; echo "requesting $MEM per pod"

k run hog --image=nginx:1.28 --overrides="{\"spec\":{\"priorityClassName\":\"low-priority\",\"containers\":[{\"name\":\"hog\",\"image\":\"nginx:1.28\",\"resources\":{\"requests\":{\"memory\":\"$MEM\"}}}]}}"
k wait --for=condition=Ready pod/hog --timeout=90s

k run vip --image=nginx:1.28 --overrides="{\"spec\":{\"priorityClassName\":\"high-priority\",\"containers\":[{\"name\":\"vip\",\"image\":\"nginx:1.28\",\"resources\":{\"requests\":{\"memory\":\"$MEM\"}}}]}}"
k wait --for=condition=Ready pod/vip --timeout=120s
k get pods
k get events --sort-by=.lastTimestamp | grep -i preempt
```{{exec}}

**Why this works**

- The scheduler places pods by **requests**, not real usage. Two pods that each request 55% of
  allocatable can never fit together on one node, however idle they are.
- When `vip` cannot fit, the scheduler looks for lower-priority pods whose removal would make room.
  `hog` (priority 10) is the one that frees enough memory, so it is evicted, and `vip` (priority
  1000, `PreemptLowerPriority`) is nominated to the node and then scheduled there.
- `hog` was created with `k run`, which makes a bare pod with no controller, so once evicted it is
  gone. A Deployment's pod would be recreated and sit in Pending.
- The `ALLOC_KI` line assumes allocatable memory is reported in `Ki`, which is normal on kubeadm
  nodes. Check the `echo` output looks sensible before you continue.

**Common mistakes**

- Requesting too much: `hog` itself stays Pending with `Insufficient memory`, so there is nothing to preempt.
- Requesting too little: both pods fit, `hog` keeps Running, and the check fails.
- Swapping the classes: a `low-priority` pod has `preemptionPolicy: Never` and a lower value, so it
  just waits and evicts nothing.
- Setting a memory **limit** but no request: for this the scheduler only looks at requests. (If a
  container sets only a limit, the request defaults to the limit, but be explicit.)

**Check it yourself**

```plain
k get pods hog vip -o wide
k get events --sort-by=.lastTimestamp | grep -iE 'preempt|hog|vip' | tail -5
```{{exec}}

</details>
