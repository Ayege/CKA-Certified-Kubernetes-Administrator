## Task

Make preemption actually happen and observe it.

1. Create a pod `hog` with `priorityClassName: low-priority` requesting a **huge** amount of memory
   — enough that a second copy could not possibly fit (try `4Gi`). Confirm it is Running.
2. Create a pod `vip` with `priorityClassName: high-priority` requesting the **same** amount.
3. Watch: the scheduler cannot fit `vip`, so it evicts `hog` to make room.

When you press Check, `vip` must be Running and `hog` must be gone or Pending.

<details><summary>Hint</summary>

If your node has plenty of memory, both will simply fit and nothing gets preempted. Check capacity
first and pick a request just over half of allocatable:

```plain
k describe node | grep -A5 Allocatable
```{{copy}}

Watch it happen: `k get events --sort-by=.lastTimestamp | grep -i preempt`

</details>

<details><summary>Solution</summary>

```plain
MEM=4Gi
k run hog --image=nginx:1.28 --overrides="{\"spec\":{\"priorityClassName\":\"low-priority\",\"containers\":[{\"name\":\"hog\",\"image\":\"nginx:1.28\",\"resources\":{\"requests\":{\"memory\":\"$MEM\"}}}]}}"
k wait --for=condition=Ready pod/hog --timeout=60s

k run vip --image=nginx:1.28 --overrides="{\"spec\":{\"priorityClassName\":\"high-priority\",\"containers\":[{\"name\":\"vip\",\"image\":\"nginx:1.28\",\"resources\":{\"requests\":{\"memory\":\"$MEM\"}}}]}}"
k get pods -w
k get events --sort-by=.lastTimestamp | grep -i preempt
```{{exec}}

</details>
