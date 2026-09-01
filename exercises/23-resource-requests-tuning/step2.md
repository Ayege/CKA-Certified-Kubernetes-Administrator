## Task

Update the `sized-app` deployment so all 3 replicas run.

Constraints, so you cannot cheat by removing the requests entirely:

- CPU request must be **at least 50m** and lower than the original
- Memory request must be **at least 32Mi**
- Still 3 replicas

<details><summary>Hint</summary>

`k -n exercise-23 set resources deploy sized-app --requests=cpu=200m,memory=64Mi` is the one-liner.
`k edit` works too.

Pending pods are replaced, not resized — the ReplicaSet rolls out new ones with the new spec.

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-23 set resources deploy sized-app --requests=cpu=200m,memory=64Mi
k -n exercise-23 rollout status deploy/sized-app
k -n exercise-23 get pods -o wide
```{{exec}}

</details>
