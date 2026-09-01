## Task

1. PV `my-pv` — 1Gi, `ReadWriteOnce`, storageClass `manual`, `hostPath: /data/exercise-12`,
   reclaim policy **Retain**
2. Namespace `exercise-12`, PVC `my-pvc` — requests 500Mi, `ReadWriteOnce`, storageClass `manual`
3. Pod `storage-consumer` in `exercise-12` mounting `my-pvc` at `/data`
4. Write a file into the volume from inside the pod

<details><summary>Solution</summary>

```plain
k create ns exercise-12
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

</details>
