## Task

`exercise-25` and `/mnt/k8s-pv` already exist.

1. StorageClass `local-storage` — provisioner `kubernetes.io/no-provisioner`,
   `volumeBindingMode: WaitForFirstConsumer`
2. PersistentVolume `local-pv-1` — 1Gi, `ReadWriteOnce`, class `local-storage`,
   `local.path: /mnt/k8s-pv`, with node affinity pinning it to this node

<details><summary>Hint</summary>

A `local` PV **must** have `nodeAffinity` — the API server rejects it otherwise.

```plain
k get nodes -o jsonpath='{.items[0].metadata.name}'
```{{copy}}

</details>

<details><summary>Solution</summary>

```plain
NODE=$(k get nodes -o jsonpath='{.items[0].metadata.name}')
cat <<EOF | k apply -f -
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata: {name: local-storage}
provisioner: kubernetes.io/no-provisioner
volumeBindingMode: WaitForFirstConsumer
---
apiVersion: v1
kind: PersistentVolume
metadata: {name: local-pv-1}
spec:
  capacity: {storage: 1Gi}
  accessModes: ["ReadWriteOnce"]
  storageClassName: local-storage
  local: {path: /mnt/k8s-pv}
  nodeAffinity:
    required:
      nodeSelectorTerms:
      - matchExpressions:
        - key: kubernetes.io/hostname
          operator: In
          values: ["$NODE"]
EOF
```{{exec}}

</details>
