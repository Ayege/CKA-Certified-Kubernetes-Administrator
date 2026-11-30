## Task

You are offering node-local disk to workloads. Create a StorageClass that delays binding, and a
`local` PersistentVolume backed by a directory on this node.

Both objects are cluster-scoped. Namespace `exercise-25` and directory `/mnt/k8s-pv` already exist.

1. StorageClass `local-storage`: provisioner `kubernetes.io/no-provisioner`,
   `volumeBindingMode: WaitForFirstConsumer`
2. PersistentVolume `local-pv-1`: capacity `1Gi`, access mode `ReadWriteOnce`,
   `storageClassName: local-storage`, `local.path: /mnt/k8s-pv`, and `nodeAffinity` that pins it to
   this node (the first node in `k get nodes`)

<details><summary>What the checker verifies</summary>

- StorageClass `local-storage` exists with provisioner `kubernetes.io/no-provisioner`
- Its `volumeBindingMode` is `WaitForFirstConsumer`
- PV `local-pv-1` has capacity `1Gi`, access mode `ReadWriteOnce` and class `local-storage`
- Its `local.path` is `/mnt/k8s-pv`
- Its node affinity lists the first node's name
- The PV is `Available`, so nothing is bound to it yet

</details>

<details><summary>Hint</summary>

- There is no `kubectl create storageclass` or `create pv`. Copy the YAML from the docs and edit it.
- A `local` PV **must** have `spec.nodeAffinity.required.nodeSelectorTerms`, and the API rejects it
  otherwise. Match on the `kubernetes.io/hostname` label.
- Node name: `k get nodes -o jsonpath='{.items[0].metadata.name}'`
- Docs: [Storage Classes, Local](https://kubernetes.io/docs/concepts/storage/storage-classes/#local)
  and [Volumes, local](https://kubernetes.io/docs/concepts/storage/volumes/#local). Both have
  ready-to-copy YAML.

</details>

<details><summary>Solution</summary>

```plain
NODE=$(k get nodes -o jsonpath='{.items[0].metadata.name}'); echo "pinning to $NODE"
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

**Why this works**

- `kubernetes.io/no-provisioner` means "never create volumes automatically". The class only
  matches PVCs to PVs you created yourself.
- `WaitForFirstConsumer` makes the binder wait until a pod that uses the claim is scheduled.
- A `local` volume only exists on one machine. `nodeAffinity` tells the scheduler that any pod
  using this PV has to run on `$NODE`.
- The heredoc delimiter is **unquoted** (`<<EOF`) so the shell substitutes `$NODE`. With `<<'EOF'`
  the literal text `$NODE` would end up in the PV.
- The PV is `Available` because no claim has asked for it yet.

**Common mistakes**

- Leaving out `nodeAffinity`: the API rejects the PV with
  `spec.nodeAffinity: Required value: Local volume requires node affinity`.
- Quoting the heredoc (`<<'EOF'`): the affinity value becomes the literal `$NODE`, the PV never
  matches a node, and pods using it stay Pending.
- `storageClassName` typo between PV and PVC, e.g. `local-storge`: the PVC never binds, even after
  the pod starts.
- Using `hostPath:` instead of `local:`: a hostPath volume has no node affinity, and the checker
  reads `spec.local.path`.

**Check it yourself**

```plain
k get sc local-storage
k get pv local-pv-1
k get pv local-pv-1 -o jsonpath='{.spec.nodeAffinity.required.nodeSelectorTerms[0].matchExpressions[0].values}{"\n"}'
```{{exec}}

</details>
