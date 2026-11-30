## 25 — StorageClass: WaitForFirstConsumer

With `volumeBindingMode: WaitForFirstConsumer`, a PVC deliberately stays `Pending` until a pod
references it. That is not a bug — it lets the scheduler pick the node **first** and then bind a
volume that actually exists there.

`Immediate` binding would pick a volume straight away and possibly strand the pod on the wrong node.

On the exam, a Pending PVC is one of three things: this, a `storageClassName` typo, or no matching
PV. Learn to tell them apart in seconds.
