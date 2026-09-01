### Q4 — 6 points

In namespace `data`:

- StorageClass `exam-local` — `kubernetes.io/no-provisioner`, `WaitForFirstConsumer`, and the
  cluster **default** StorageClass
- PersistentVolume `exam-pv` — 2Gi, `ReadWriteOnce`, class `exam-local`, local path `/mnt/exam-pv`,
  pinned to `controlplane`
- PVC `exam-pvc` — 2Gi, `ReadWriteOnce`, **without naming a storageClassName**, which must bind once
  a consumer exists
- Pod `writer` — `busybox:1.36`, `sleep 3600`, mounting `exam-pvc` at `/srv`
