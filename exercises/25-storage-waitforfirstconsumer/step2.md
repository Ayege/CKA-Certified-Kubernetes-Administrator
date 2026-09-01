## Task

Create PVC `local-pvc` in `exercise-25`: 1Gi, `ReadWriteOnce`, `storageClassName: local-storage`.

Then read its events and confirm you understand why it is Pending:

```plain
k -n exercise-25 describe pvc local-pvc | tail -8
```{{copy}}

**This step passes only while the PVC is still Pending.** Do not create the pod yet.

<details><summary>Solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: local-pvc, namespace: exercise-25}
spec:
  accessModes: ["ReadWriteOnce"]
  storageClassName: local-storage
  resources:
    requests: {storage: 1Gi}
EOF
k -n exercise-25 get pvc
```{{exec}}

</details>
