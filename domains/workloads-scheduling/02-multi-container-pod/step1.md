## Task

An application writes its logs to a file instead of stdout, so `kubectl logs` shows nothing useful.
Add a sidecar that streams that file to its own stdout, where the cluster's logging can pick it up.

Namespace `exercise-02` already exists. In it, create Pod `logger` with:

1. A **native sidecar**: init container `log-agent`, image `busybox:1.36`, `restartPolicy: Always`,
   running `tail -F /var/log/app/app.log`
2. A main container `app`, image `busybox:1.36`, that appends a line to `/var/log/app/app.log`
   every 3 seconds
3. An `emptyDir` volume named `log-volume`, mounted at `/var/log/app` in **both** containers

Then read the sidecar's logs (`log-agent`) and confirm you see the app's lines.

<details><summary>What the checker verifies</summary>

- Pod `logger` exists in `exercise-02` and is `Running`
- `log-agent` is listed under `initContainers` (not `containers`)
- `log-agent` has `restartPolicy: Always`, which is what makes it a native sidecar
- A main container named `app` exists
- Volume `log-volume` is an `emptyDir`
- At least two containers mount a volume at `/var/log/app`
- The sidecar reports ready
- `kubectl logs logger -c log-agent` returns output

</details>

<details><summary>Hint</summary>

Start from `k run logger -n exercise-02 --image=busybox:1.36 $do > pod.yaml`, then add an
`initContainers:` list next to `containers:`. The key field is `initContainers[].restartPolicy`.
Watch the case of `tail -F`.
Docs: [Sidecar Containers](https://kubernetes.io/docs/concepts/workloads/pods/sidecar-containers/)
and [Volumes: emptyDir](https://kubernetes.io/docs/concepts/storage/volumes/#emptydir).

</details>

<details><summary>Solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: Pod
metadata: {name: logger, namespace: exercise-02}
spec:
  initContainers:
  - name: log-agent
    image: busybox:1.36
    restartPolicy: Always
    command: ["sh","-c","tail -F /var/log/app/app.log"]
    volumeMounts: [{name: log-volume, mountPath: /var/log/app}]
  containers:
  - name: app
    image: busybox:1.36
    command: ["sh","-c","while true; do echo \"$(date) hello\" >> /var/log/app/app.log; sleep 3; done"]
    volumeMounts: [{name: log-volume, mountPath: /var/log/app}]
  volumes:
  - name: log-volume
    emptyDir: {}
EOF
k -n exercise-02 wait --for=condition=Ready pod/logger --timeout=60s
k -n exercise-02 logs logger -c log-agent
```{{exec}}

**Why this works**

- An ordinary init container must exit before the main containers start. `restartPolicy: Always`
  changes that: the kubelet starts it first, does not wait for it to finish, and keeps it running
  (restarting it if it dies) for the life of the Pod.
- `emptyDir` is a scratch directory created when the Pod starts and deleted when it goes away.
  Mounting it in both containers is how they share the file.
- `tail -F` (capital F) follows the file by name and keeps retrying until it exists. The sidecar
  starts before `app` has written anything, so this matters.
- `-c log-agent` picks the container. Without it, `kubectl logs` on a multi-container Pod shows the
  default container (`app`), which prints nothing.

**Common mistakes**

- Lowercase `tail -f`: it exits immediately because the file does not exist yet, and the sidecar
  goes into `CrashLoopBackOff`.
- Putting `restartPolicy: Always` on the Pod's `spec` instead of the init container: that is the
  Pod-level policy and does not make a sidecar. The checker reports "no native sidecar".
- Adding `log-agent` under `containers`: it runs, but it is the old pattern, so the
  `initContainers` check fails.
- Mounting the volume in only one container: the sidecar never sees the file and its logs stay empty.

**Check it yourself**

```plain
k -n exercise-02 get pod logger
k -n exercise-02 logs logger -c log-agent --tail=5
```{{exec}}

</details>
