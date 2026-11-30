## 25 — StorageClass: WaitForFirstConsumer

A StorageClass's `volumeBindingMode` decides **when** a PVC gets bound to a PV:

- `Immediate` (default): bind as soon as the PVC is created. For storage that only exists on one
  node, the volume may be chosen on a node where the pod can't run, leaving the pod stranded.
- `WaitForFirstConsumer`: leave the PVC deliberately `Pending` until a pod uses it. The scheduler
  picks the pod's node **first**, then binds a volume that exists on that node.

`local` volumes (a directory or disk on one node) need `WaitForFirstConsumer`, and they have no
dynamic provisioner, so you create the PV by hand.

On the exam, a Pending PVC is one of three things: this (working as designed), a `storageClassName`
mismatch, or no PV that matches size and access mode. Learn to tell them apart in seconds.

### What you will do

1. Create a `WaitForFirstConsumer` StorageClass and a `local` PV pinned to this node.
2. Create a PVC and see it stay Pending, on purpose.
3. Start a pod that uses the PVC, watch it bind, and write data to the volume.

The terminal waits until setup finishes. Namespace `exercise-25` and the host directory
`/mnt/k8s-pv` are pre-created.
