## 07 — StatefulSet

A Deployment treats its pods as interchangeable. A StatefulSet does not. It gives each replica:

- a **stable name**: `mysql-0`, `mysql-1`, `mysql-2`, never a random suffix;
- **ordered** start-up and shutdown: `mysql-1` does not start until `mysql-0` is Ready;
- **its own PVC** through `volumeClaimTemplates`, which stays tied to that pod name.

On the exam, the detail that matters is what happens when you delete things. Pods come and go, but
the PVCs stay. Kubernetes never deletes your data for you, not on scale-down and not when you
delete the StatefulSet.

**What you will do**

1. Build a headless Service and a 3-replica StatefulSet with per-pod storage
2. Delete a pod, scale up and down, delete the StatefulSet, and see which objects survive

The terminal waits until setup finishes. Setup pre-creates namespace `exercise-07` and installs the
`local-path` provisioner as the **default** StorageClass so your PVCs can bind. It downloads from
the internet, so give it a minute.
