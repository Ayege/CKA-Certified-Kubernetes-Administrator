## Task

An application needs durable storage backed by a directory on the node. Namespace `exercise-12`
and directory `/data/exercise-12` already exist.

1. PersistentVolume `my-pv` (PVs are cluster-scoped and have no namespace):
   - capacity `1Gi`, access mode `ReadWriteOnce`
   - `storageClassName: manual`
   - `hostPath` path `/data/exercise-12`
   - reclaim policy `Retain`
2. PersistentVolumeClaim `my-pvc` in namespace `exercise-12`: requests `500Mi`, access mode
   `ReadWriteOnce`, `storageClassName: manual`
3. Pod `storage-consumer` in namespace `exercise-12` that mounts `my-pvc` at `/data` and stays
   running (for example `busybox:1.36` running `sleep 3600`)
4. From inside the pod, write a file into `/data`

<details><summary>What the checker verifies</summary>

- PV `my-pv` exists with capacity `1Gi`, access mode `ReadWriteOnce`, `storageClassName: manual`,
  reclaim policy `Retain`, and `hostPath.path: /data/exercise-12`
- PVC `exercise-12/my-pvc` is `Bound` (it waits about a minute) and requests `500Mi`
- Pod `exercise-12/storage-consumer` is `Running`, not `Pending`
- `/data` inside that pod contains at least one file

</details>

<details><summary>Hint</summary>

There is no imperative command for PVs or PVCs, so copy the YAML from the docs page below and edit
it. `k explain pv.spec` and `k explain pvc.spec` list the field names. The reclaim policy field is
`persistentVolumeReclaimPolicy`. If the PVC stays `Pending`, `k describe pvc` tells you which
attribute didn't match.

Docs: [Configure a Pod to Use a PersistentVolume for Storage](https://kubernetes.io/docs/tasks/configure-pod-container/configure-persistent-volume-storage/)
walks through this exact pattern.

</details>

<details><summary>Solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: PersistentVolume
metadata: {name: my-pv}
spec:
  capacity: {storage: 1Gi}
  accessModes: ["ReadWriteOnce"]
  storageClassName: manual
  persistentVolumeReclaimPolicy: Retain
  hostPath: {path: /data/exercise-12}
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: my-pvc, namespace: exercise-12}
spec:
  accessModes: ["ReadWriteOnce"]
  storageClassName: manual
  resources:
    requests: {storage: 500Mi}
---
apiVersion: v1
kind: Pod
metadata: {name: storage-consumer, namespace: exercise-12}
spec:
  containers:
  - name: app
    image: busybox:1.36
    command: ["sleep","3600"]
    volumeMounts: [{name: d, mountPath: /data}]
  volumes:
  - name: d
    persistentVolumeClaim: {claimName: my-pvc}
EOF
k -n exercise-12 wait --for=condition=Ready pod/storage-consumer --timeout=90s
k -n exercise-12 exec storage-consumer -- sh -c 'echo persisted > /data/test.txt'
```{{exec}}

**Why this works**

- The PVC asks for `manual` / `ReadWriteOnce` / at least 500Mi. `my-pv` offers `manual` /
  `ReadWriteOnce` / 1Gi, so the binder pairs them and both show `Bound`.
- The pod refers to the **claim** (`claimName: my-pvc`), never to the PV directly. The PVC is the
  namespaced handle, and the PV is the cluster-level resource behind it.
- `hostPath` mounts `/data/exercise-12` on the node into the container at `/data`. The file you
  write lands on the node's disk, outside the pod's lifecycle.
- `persistentVolumeReclaimPolicy: Retain` decides what happens when the claim is deleted, which is
  what step 2 tests.

**Common mistakes**

- Putting `namespace:` on the PV. It's ignored, because PVs are cluster-scoped. Forgetting it on
  the PVC or pod is fatal, because they end up in `default`.
- A mismatched `storageClassName`, such as leaving it off the PVC. The default StorageClass would be
  used instead, so the PVC never binds to `my-pv` and the pod stays `Pending`.
- Using `ReadWriteMany` on one side and `ReadWriteOnce` on the other. That's no match, so the PVC
  stays `Pending`.
- Writing to the wrong path inside the pod (for example `/tmp`). The "file in /data" check fails.

**Check it yourself**

```plain
k get pv my-pv
k -n exercise-12 get pvc my-pvc
k -n exercise-12 exec storage-consumer -- ls -l /data
ls -l /data/exercise-12
```{{exec}}

</details>
