## Task

1. Delete pod `mysql-1` and confirm it comes back **with the same name and the same PVC**
2. Scale to 5, then back to 3
3. Delete the StatefulSet **without** deleting the pods' data, then confirm the PVCs are still there

<details><summary>Hint</summary>

`k delete sts mysql --cascade=orphan` leaves the pods running. Plain `k delete sts mysql` removes
the pods but still leaves every PVC behind — that is the point of the exercise.

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-07 delete pod mysql-1
k -n exercise-07 get pods -w
k -n exercise-07 scale sts mysql --replicas=5
k -n exercise-07 scale sts mysql --replicas=3
k -n exercise-07 delete sts mysql
k -n exercise-07 get pvc
```{{exec}}

</details>
