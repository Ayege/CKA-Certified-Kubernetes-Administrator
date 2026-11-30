## Task

1. Mark `node01` unschedulable **without** evicting anything yet, and confirm it shows
   `SchedulingDisabled`
2. Then drain it — keep the DaemonSet pods, discard emptyDir data
3. Confirm no evictable workload pods remain on `node01` and `resilient` is still fully available

<details><summary>Hint</summary>

`k drain node01 --ignore-daemonsets --delete-emptydir-data`. If it still refuses, read the error —
it names the object and the flag.

</details>

<details><summary>Solution</summary>

```plain
k cordon node01
k get nodes
k drain node01 --ignore-daemonsets --delete-emptydir-data --force
k get pods -o wide
```{{exec}}

</details>
