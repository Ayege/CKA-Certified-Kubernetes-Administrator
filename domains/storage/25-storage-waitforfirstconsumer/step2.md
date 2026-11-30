## Task

Claim the storage, and see for yourself that a Pending PVC can be correct.

1. PVC `local-pvc` in namespace `exercise-25`: request `1Gi`, access mode `ReadWriteOnce`,
   `storageClassName: local-storage`
2. Read its events and confirm why it is Pending:

```plain
k -n exercise-25 describe pvc local-pvc | tail -8
```{{copy}}

**This step only passes while the PVC is still Pending.** Don't create the pod yet; that is step 3.

<details><summary>What the checker verifies</summary>

- PVC `local-pvc` exists in `exercise-25`
- Its `storageClassName` is `local-storage`
- It requests `1Gi` with access mode `ReadWriteOnce`
- Its phase is `Pending`. If it is already `Bound`, a pod is using it too early.

</details>

<details><summary>Hint</summary>

- No imperative command creates a PVC. Write a short manifest:
  `accessModes`, `storageClassName`, `resources.requests.storage`.
- The event you are looking for says `WaitForFirstConsumer`.
- Docs: [Persistent Volumes, PersistentVolumeClaims](https://kubernetes.io/docs/concepts/storage/persistent-volumes/#persistentvolumeclaims)
  and [Storage Classes, Volume binding mode](https://kubernetes.io/docs/concepts/storage/storage-classes/#volume-binding-mode).

</details>

<details><summary>Solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: local-pvc, namespace: exercise-25}
spec:
  accessModes: ["ReadWriteOnce"]
  storageClassName: local-storage
  resources:
    requests: {storage: 1Gi}
EOF
k -n exercise-25 get pvc local-pvc
k -n exercise-25 describe pvc local-pvc | tail -8
```{{exec}}

**Why this works**

- The PVC matches `local-pv-1` on class, size and access mode, but the class says
  `WaitForFirstConsumer`. So the binder records the event
  `waiting for first consumer to be created before binding` and does nothing yet.
- That is the expected, healthy state. Binding happens in step 3, when a pod using this claim is scheduled.
- Unlike the PV and StorageClass, a PVC is **namespaced**, so it must be in `exercise-25` where the
  pod will run.

**Common mistakes**

- Reading Pending as broken and "fixing" it, e.g. by changing the class to one with `Immediate`
  binding: the checker requires `local-storage`.
- Creating the pod early: the PVC binds and this step fails. Delete the pod and the PVC, then
  recreate the PVC (the PV may need recreating too if it shows `Released`).
- Requesting `1G` instead of `1Gi`: they are different units (10^9 vs 2^30 bytes), and the checker
  wants `1Gi` exactly.

**Check it yourself**

```plain
k -n exercise-25 get pvc local-pvc
k get pv local-pv-1
```{{exec}}

</details>
