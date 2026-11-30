## Task

Pod `app-pod` in `exercise-25` — `busybox:1.36`, `sleep 3600`, mounting `local-pvc` at `/data`.

Then write `hello` to `/data/test.txt`, read it back, and confirm the PVC has moved to `Bound`.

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
k -n exercise-25 get pvc
```{{exec}}

</details>
