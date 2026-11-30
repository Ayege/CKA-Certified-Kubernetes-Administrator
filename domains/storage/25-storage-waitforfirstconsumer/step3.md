## Task

Now give the claim its consumer and watch the binding happen.

1. Pod `app-pod` in namespace `exercise-25`: image `busybox:1.36`, command `sleep 3600`, mounting
   PVC `local-pvc` at `/data`
2. Write `hello` to `/data/test.txt` inside the pod and read it back
3. Confirm the PVC has moved to `Bound`

<details><summary>What the checker verifies</summary>

- `app-pod` exists in `exercise-25` and is `Running` (it waits up to about 60s)
- Its first volume references the claim `local-pvc`
- A container mount at `/data` exists
- PVC `local-pvc` is `Bound`
- PV `local-pv-1` is `Bound`, and its `claimRef` points at `local-pvc`
- `/data/test.txt` inside the pod contains exactly `hello`

</details>

<details><summary>Hint</summary>

- Generate the pod with `k run app-pod --image=busybox:1.36 $do --command -- sleep 3600`, then add
  `volumes[].persistentVolumeClaim.claimName` and `volumeMounts[].mountPath`.
- `k exec POD -- sh -c '...'` runs a command with a redirect inside the container.
- Docs: [Configure a Pod to Use a PersistentVolume for Storage](https://kubernetes.io/docs/tasks/configure-pod-container/configure-persistent-volume-storage/),
  see [Create a Pod](https://kubernetes.io/docs/tasks/configure-pod-container/configure-persistent-volume-storage/#create-a-pod).

</details>

<details><summary>Solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: Pod
metadata: {name: app-pod, namespace: exercise-25}
spec:
  containers:
  - name: app
    image: busybox:1.36
    command: ["sleep","3600"]
    volumeMounts: [{name: data, mountPath: /data}]
  volumes:
  - name: data
    persistentVolumeClaim: {claimName: local-pvc}
EOF
k -n exercise-25 wait --for=condition=Ready pod/app-pod --timeout=90s
k -n exercise-25 exec app-pod -- sh -c 'echo hello > /data/test.txt'
k -n exercise-25 exec app-pod -- cat /data/test.txt
k -n exercise-25 get pvc local-pvc
```{{exec}}

**Why this works**

- The pod is the "first consumer". The scheduler sees the unbound claim, checks the PV's node
  affinity, picks the matching node, and only then binds `local-pvc` to `local-pv-1`.
- `volumes[].persistentVolumeClaim.claimName` links the pod to the claim, and `volumeMounts`
  (matched by the volume `name`, here `data`) decides where it appears in the container.
- `sh -c '...'` is needed because the `>` redirect has to run **inside** the container. Without it,
  your own shell would try to write the file on the host.
- The file actually lands in `/mnt/k8s-pv/test.txt` on the node, so it outlives the pod.

**Common mistakes**

- `volumeMounts.name` not matching `volumes.name`: the pod is rejected with
  `volumeMounts[0].name: Not found`.
- `k exec app-pod -- echo hello > /data/test.txt`: the redirect runs on your terminal's host, not in
  the pod, so the file inside the pod never changes.
- Wrong namespace for the pod: a pod can only use a PVC in its own namespace, so it stays Pending
  with `persistentvolumeclaim "local-pvc" not found`.
- Exec-ing before the pod is Ready: `k exec` fails with `container not found`. Wait first.

**Check it yourself**

```plain
k -n exercise-25 get pvc local-pvc
k get pv local-pv-1 -o custom-columns=NAME:.metadata.name,STATUS:.status.phase,CLAIM:.spec.claimRef.name
ls -l /mnt/k8s-pv/
```{{exec}}

</details>
