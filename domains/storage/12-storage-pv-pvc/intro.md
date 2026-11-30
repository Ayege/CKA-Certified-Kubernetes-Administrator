## 12 — Storage: PV & PVC

This is **static provisioning**: you create the PersistentVolume (PV) yourself, then a
PersistentVolumeClaim (PVC) asks for storage, and the control plane binds the claim to a PV that
fits. "Fits" means three things must match: **storageClassName**, **access mode**, and
**capacity**. If any of them don't, the claim sits `Pending` forever.

Note the asymmetry that catches people: a PVC requesting 500Mi will happily bind to a 1Gi PV. The PV
must be **at least** as big as the request, not equal to it. Once bound, the whole PV belongs to
that claim.

**What you will do**

1. Create a PV, a PVC that binds to it, and a pod that writes data into it
2. Replace the pod to prove the data persists, then delete the claim and see what `Retain` does

The terminal waits until setup finishes. Setup pre-creates namespace `exercise-12` and the host
directory `/data/exercise-12` (this is a single-node cluster, so the pod runs on the same machine).
