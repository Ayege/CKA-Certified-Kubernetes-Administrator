## Task

Prove the data outlives the pod, then see what the `Retain` policy does when the claim goes away.
Everything is in namespace `exercise-12`.

1. Delete pod `storage-consumer`.
2. Create pod `storage-consumer-2` (`busybox:1.36`, `sleep 3600`) that mounts the **same** PVC
   `my-pvc` at `/data`, and confirm `test.txt` is still there.
3. Release the claim: delete pod `storage-consumer-2`, **then** delete PVC `my-pvc`.
4. Check the status of PV `my-pv`, and confirm the file is still on the node at `/data/exercise-12`.

<details><summary>What the checker verifies</summary>

- `/data/exercise-12` on the node still contains your file, so the data outlived both pods and the
  claim
- pods `storage-consumer` and `storage-consumer-2` are both deleted
- PVC `exercise-12/my-pvc` **no longer exists** (a PVC stuck in `Terminating` fails, with a message
  saying why)
- PV `my-pv` still exists and is in phase `Released`. `Available` would mean the reclaim policy
  wasn't `Retain`, and a missing PV fails too.

</details>

<details><summary>Hint</summary>

A PVC that a pod is using is protected by the `kubernetes.io/pvc-protection` finalizer.
`k delete pvc` leaves it in `Terminating` until no pod uses it, so delete the pod first. With
`Retain`, the PV doesn't go back to `Available` when the claim is gone. It goes to `Released` and
keeps your data.

Docs: [Persistent Volumes — Storage Object in Use Protection](https://kubernetes.io/docs/concepts/storage/persistent-volumes/#storage-object-in-use-protection),
[Reclaiming — Retain](https://kubernetes.io/docs/concepts/storage/persistent-volumes/#retain).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-12 delete pod storage-consumer
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: Pod
metadata: {name: storage-consumer-2, namespace: exercise-12}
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
k -n exercise-12 wait --for=condition=Ready pod/storage-consumer-2 --timeout=90s
k -n exercise-12 exec storage-consumer-2 -- cat /data/test.txt
```{{exec}}

The data survived the pod. Now release the claim, pod first:

```plain
k -n exercise-12 delete pod storage-consumer-2 $now
k -n exercise-12 delete pvc my-pvc
k get pv my-pv
ls -l /data/exercise-12
```{{exec}}

**Why this works**

- The new pod mounts the same claim, which is bound to the same PV and the same host directory, so
  `test.txt` is still there. Pods are disposable; the claim and volume are the durable part.
- The `kubernetes.io/pvc-protection` finalizer stops a claim from disappearing while a pod uses it.
  Deleting the pod first lets the PVC deletion complete straight away.
- Once the claim is gone, a `Retain` PV moves to `Released`. It still holds the data and still has a
  `claimRef` to the old claim, so no new PVC can bind to it until an admin cleans it up (deletes the
  PV, or clears `spec.claimRef`). That's the point of `Retain`: nothing is wiped automatically.

**Common mistakes**

- Deleting the PVC while `storage-consumer-2` still runs. The command hangs and the PVC sits in
  `Terminating`. Press `Ctrl+C`, delete the pod, and the PVC finishes deleting by itself.
- Removing the finalizer by hand to force it. That works, but it's how you lose data in real life.
  Don't build the habit.
- Expecting the PV to become `Available` again. With `Retain` that only happens if you clear
  `claimRef` yourself.
- Creating the second pod with a different `claimName`. It stays `Pending` or mounts empty storage.

**Check it yourself**

```plain
k get pv my-pv -o custom-columns=NAME:.metadata.name,PHASE:.status.phase,POLICY:.spec.persistentVolumeReclaimPolicy,CLAIM:.spec.claimRef.name
k -n exercise-12 get pvc,pods
cat /data/exercise-12/test.txt
```{{exec}}

</details>
