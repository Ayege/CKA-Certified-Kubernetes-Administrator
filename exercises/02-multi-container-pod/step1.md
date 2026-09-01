## Task

Namespace `exercise-02`, pod `logger`:

- **native sidecar** init container `log-agent`, image `busybox:1.36`, `restartPolicy: Always`,
  command `tail -F /var/log/app/app.log`
- main container `app`, image `busybox:1.36`, writing a line to `/var/log/app/app.log` every 3s
- both mount an `emptyDir` volume named `log-volume` at `/var/log/app`

Then read the sidecar's logs and confirm you see the app's output.

<details><summary>Hint</summary>

Capital `-F` in `tail` waits for a file that does not exist yet. Lowercase `-f` exits immediately
and your sidecar crash-loops.

</details>

<details><summary>Solution</summary>

```plain
k create ns exercise-02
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
k -n exercise-02 logs logger -c log-agent
```{{exec}}

</details>
