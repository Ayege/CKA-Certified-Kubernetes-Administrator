## 07 — StatefulSet

A StatefulSet gives you three things a Deployment does not: **stable names**, **ordered** creation
and deletion, and **one PVC per replica** via `volumeClaimTemplates`.

The exam-relevant detail is what happens on delete: the pods go, the PVCs stay. Kubernetes will
never delete your data for you.

A `local-path` StorageClass is pre-installed and set as default so the PVCs can actually bind.
