## Task

Prove what a StatefulSet keeps and what it throws away. Everything is in namespace `exercise-07`.

1. Delete pod `mysql-1`. Confirm it comes back with **the same name** and still uses PVC
   `data-mysql-1`.
2. Scale StatefulSet `mysql` to `5` replicas, then back to `3`.
3. Delete StatefulSet `mysql`. Then confirm that PVCs `data-mysql-0`, `data-mysql-1` and
   `data-mysql-2` still exist and are `Bound`.

<details><summary>What the checker verifies</summary>

- StatefulSet `exercise-07/mysql` **no longer exists**
- At least 3 PVCs named `data-mysql-*` still exist, and at least 3 of them are `Bound`
- PVCs `data-mysql-0`, `data-mysql-1` and `data-mysql-2` each still exist
- (info only) It notes whether `data-mysql-3` and `data-mysql-4` from the scale-up are also still there

</details>

<details><summary>Hint</summary>

`k scale sts` works just like it does for Deployments. To see which PVC a pod uses, look at
`spec.volumes` in `k get pod mysql-1 -o yaml`. A plain `k delete sts mysql` removes the pods but
leaves every PVC behind. `--cascade=orphan` would leave the pods running too.

Docs: [StatefulSets — Deployment and Scaling Guarantees](https://kubernetes.io/docs/concepts/workloads/controllers/statefulset/#deployment-and-scaling-guarantees),
[PersistentVolumeClaim retention](https://kubernetes.io/docs/concepts/workloads/controllers/statefulset/#persistentvolumeclaim-retention).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-07 delete pod mysql-1
k -n exercise-07 get pods -w
```{{exec}}

Press `Ctrl+C` once `mysql-1` is `Running` again, then:

```plain
k -n exercise-07 get pod mysql-1 -o jsonpath='{.spec.volumes[?(@.name=="data")].persistentVolumeClaim.claimName}{"\n"}'
k -n exercise-07 scale sts mysql --replicas=5
k -n exercise-07 rollout status sts mysql
k -n exercise-07 scale sts mysql --replicas=3
k -n exercise-07 delete sts mysql
k -n exercise-07 get pvc
```{{exec}}

**Why this works**

- A deleted StatefulSet pod is recreated with the **same ordinal**, so it reattaches to the same
  `data-mysql-1` PVC. That's how a database replica gets its data back after a restart.
- Scaling to 5 creates `mysql-3` and `mysql-4` in order, each with its own PVC. Scaling back to 3
  removes the highest ordinals first, but **their PVCs stay**. Scale up again and those pods get
  the same data back.
- Deleting the StatefulSet deletes its pods. The PVCs are kept because the default
  `persistentVolumeClaimRetentionPolicy` is `Retain`, so they survive along with the data.

**Common mistakes**

- Expecting scale-down to free storage. It doesn't. To reclaim the space, delete the
  `data-mysql-N` PVCs yourself.
- Deleting the PVCs "to clean up". The checker needs `data-mysql-0` to `data-mysql-2` to still exist.
- Scaling back to 3 before `mysql-4` exists. It's harmless, but you miss seeing the ordered start-up.
  `rollout status` waits for it.

**Check it yourself**

```plain
k -n exercise-07 get sts
k -n exercise-07 get pvc
```{{exec}}

</details>
