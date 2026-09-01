## Task

Pod `app` in `exercise-03`, image `busybox:1.36`, command `sleep 3600`, which:

- gets `APP_MODE` and `LOG_LEVEL` as env vars from the ConfigMap
- gets `DB_USER` and `DB_PASS` as env vars from the Secret
- mounts the **whole** ConfigMap as files under `/etc/config/`

<details><summary>Solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: Pod
metadata: {name: app, namespace: exercise-03}
spec:
  containers:
  - name: app
    image: busybox:1.36
    command: ["sleep","3600"]
    envFrom:
    - configMapRef: {name: app-config}
    - secretRef: {name: db-creds}
    volumeMounts:
    - {name: cfg, mountPath: /etc/config}
  volumes:
  - name: cfg
    configMap: {name: app-config}
EOF
k -n exercise-03 exec app -- env | grep -E 'APP_MODE|LOG_LEVEL|DB_'
k -n exercise-03 exec app -- ls /etc/config
```{{exec}}

</details>
