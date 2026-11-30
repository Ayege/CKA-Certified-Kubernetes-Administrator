## Done

**Takeaways**

- A PVC binds to a PV only when **storageClassName**, **access mode** and **capacity** (PV ≥
  request) all match. Leaving `storageClassName` unset and setting it to `""` are different things.
- Pods reference the **claim**, never the PV. PVs are cluster-scoped. PVCs and pods are namespaced.
- A PVC in use by a pod is protected by the `kubernetes.io/pvc-protection` finalizer. Deleting it
  leaves it `Terminating` until the pod is gone.
- Reclaim policies: `Retain` → PV becomes `Released`, data kept, manual cleanup. `Delete` → PV
  and backing storage are removed with the claim.

**Pending-PVC triage, fastest first**

```plain
k describe pvc NAME -n NS            # the Events name the actual mismatch
k get pv                             # is there an Available PV with the same class/mode/size?
k get pvc NAME -n NS -o yaml | grep -A3 -E 'storageClassName|accessModes|requests'
```{{copy}}

**Docs**

- [Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
- [Configure a Pod to Use a PersistentVolume for Storage](https://kubernetes.io/docs/tasks/configure-pod-container/configure-persistent-volume-storage/)
- [Reclaiming — Retain](https://kubernetes.io/docs/concepts/storage/persistent-volumes/#retain)
- [Storage Object in Use Protection](https://kubernetes.io/docs/concepts/storage/persistent-volumes/#storage-object-in-use-protection)
- [Volumes — hostPath](https://kubernetes.io/docs/concepts/storage/volumes/#hostpath)
