## Task

1. Make `node01` schedulable again
2. Scale `resilient` to 6 replicas
3. Confirm at least one of the new pods lands on `node01`

<details><summary>Solution</summary>

```plain
k uncordon node01
k scale deploy resilient --replicas=6
k rollout status deploy/resilient
k get pods -o wide
```{{exec}}

</details>
