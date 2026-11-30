## 12 — Storage: PV & PVC

Static provisioning: you create the PV yourself, and the control plane matches a PVC to it by
**storageClassName, access mode, and capacity**. All three must fit or the claim sits Pending.

Note the asymmetry that catches people: a PVC requesting 500Mi will happily bind to a 1Gi PV. The PV
must be **at least** as big, not equal.
