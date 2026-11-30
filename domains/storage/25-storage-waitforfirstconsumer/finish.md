## Done

Takeaways:

- `WaitForFirstConsumer` keeps a PVC Pending until a pod uses it, and that is correct. The
  scheduler chooses the node first, then the volume.
- `local` PVs need `nodeAffinity` and a StorageClass with `kubernetes.io/no-provisioner`. There is
  no dynamic provisioning, so you create the PV yourself.
- StorageClass and PV are cluster-scoped. A PVC is namespaced and must be in the same namespace as
  the pod using it.
- Binding requires matching `storageClassName`, enough capacity, and a compatible access mode.

Pending-PVC triage, fastest first:

1. `k get sc NAME -o jsonpath='{.volumeBindingMode}'`: if it's WaitForFirstConsumer with no pod
   yet, nothing is wrong.
2. `k describe pvc NAME`: the events name the real problem.
3. Compare `storageClassName` on PVC and PV character by character.
4. Check that capacity and access modes actually match.

Fastest exam commands:

```plain
k get pv,pvc -A
k describe pvc NAME | tail -8
k get pv NAME -o jsonpath='{.spec.claimRef.name}{"\n"}'
```{{copy}}

### Docs

- [Storage Classes, Volume binding mode](https://kubernetes.io/docs/concepts/storage/storage-classes/#volume-binding-mode)
- [Storage Classes, Local](https://kubernetes.io/docs/concepts/storage/storage-classes/#local)
- [Volumes, local](https://kubernetes.io/docs/concepts/storage/volumes/#local)
- [Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
- [Configure a Pod to Use a PersistentVolume for Storage](https://kubernetes.io/docs/tasks/configure-pod-container/configure-persistent-volume-storage/)
