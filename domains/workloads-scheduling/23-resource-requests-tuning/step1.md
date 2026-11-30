## Task

Work out what will actually fit, and record it.

1. Find total **allocatable** CPU across schedulable nodes, and how much is already requested
2. Calculate a per-pod CPU request that lets all 3 replicas schedule
3. Record your findings in a ConfigMap `capacity-report` in `exercise-23` with exactly these keys:
   - `node-allocatable-cpu` — total allocatable CPU in millicores, digits only (e.g. `4000`)
   - `per-pod-cpu` — your chosen per-pod request in millicores, digits only (e.g. `200`)

Your `per-pod-cpu` must be at least `50` and small enough that 3 of them fit in what is free.

<details><summary>Hint</summary>

```plain
k get nodes -o json | jq -r '.items[] | .metadata.name + " " + .status.allocatable.cpu'
k describe node | grep -A8 "Allocated resources"
```{{copy}}

`k describe node` gives you requested vs allocatable as a percentage, which is the fastest read.
Note that `2` and `2000m` are the same number written differently.

</details>

<details><summary>Solution</summary>

```plain
k describe nodes | grep -A8 "Allocated resources"
# say allocatable is 2000m per node across 2 nodes = 4000m, with ~900m already requested
k -n exercise-23 create cm capacity-report \
  --from-literal=node-allocatable-cpu=4000 \
  --from-literal=per-pod-cpu=200
```{{exec}}

</details>
