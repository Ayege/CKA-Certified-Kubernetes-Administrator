## Task

Now wire the configuration into the application. It reads its settings and login from environment
variables, and also expects the settings as files under `/etc/config/`.

In namespace `exercise-03`, create Pod `app`, image `busybox:1.36`, command `sleep 3600`, that:

1. Gets `APP_MODE` and `LOG_LEVEL` as environment variables from ConfigMap `app-config`
2. Gets `DB_USER` and `DB_PASS` as environment variables from Secret `db-creds`
3. Mounts the **whole** ConfigMap `app-config` as files under `/etc/config/`

<details><summary>What the checker verifies</summary>

- Pod `app` exists in `exercise-03` and is `Running` (the checker execs into it)
- `env` inside the container shows `APP_MODE=production` and `LOG_LEVEL=debug`
- `env` shows `DB_USER=admin` and `DB_PASS=s3cretP@ss`
- `/etc/config/` contains the files `APP_MODE` and `LOG_LEVEL`
- `/etc/config/APP_MODE` contains `production`

</details>

<details><summary>Hint</summary>

`envFrom` with `configMapRef` and `secretRef` imports every key of each object at once. For the
files, add a `configMap` volume and a `volumeMount` at `/etc/config`.
Field paths: `k explain pod.spec.containers.envFrom` and `k explain pod.spec.volumes.configMap`.
Docs: [Configure a Pod to Use a ConfigMap](https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/#configure-all-key-value-pairs-in-a-configmap-as-container-environment-variables)
and [Distribute Credentials Securely Using Secrets](https://kubernetes.io/docs/tasks/inject-data-application/distribute-credentials-secure/).

</details>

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
k -n exercise-03 wait --for=condition=Ready pod/app --timeout=60s
k -n exercise-03 exec app -- env | grep -E 'APP_MODE|LOG_LEVEL|DB_'
k -n exercise-03 exec app -- ls /etc/config
```{{exec}}

**Why this works**

- `envFrom` turns every key of the referenced ConfigMap or Secret into an environment variable with
  the same name. One block replaces four separate `env` entries.
- Secret values are decoded automatically before they reach the container, so the app sees
  `s3cretP@ss`, not base64.
- A `configMap` volume writes one file per key. Mounting it at `/etc/config` gives
  `/etc/config/APP_MODE` and `/etc/config/LOG_LEVEL`.
- `command: ["sleep","3600"]` keeps busybox alive. Without a long-running command it exits at once
  and the Pod crash-loops.

**Common mistakes**

- Using `env.valueFrom.configMapKeyRef` for each key: it works, but it is slower to type. Use it only
  when the env var name must differ from the key name.
- Omitting the `sleep` command: busybox exits immediately and the checker cannot exec into it.
- Mounting with `subPath`: that mounts a single file and those files never update when the
  ConfigMap changes.
- Creating the Pod before the ConfigMap or Secret exists: it sits in `CreateContainerConfigError`
  until they do.

**Check it yourself**

```plain
k -n exercise-03 exec app -- cat /etc/config/APP_MODE; echo
k -n exercise-03 exec app -- printenv DB_USER
```{{exec}}

</details>
