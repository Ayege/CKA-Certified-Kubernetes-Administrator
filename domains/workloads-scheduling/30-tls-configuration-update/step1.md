## Task

1. Edit the ConfigMap `nginx-tls-conf` so `ssl_protocols` allows **both** `TLSv1.2` and `TLSv1.3`
2. Trigger a restart so the running pods pick it up
3. Confirm the deployment is available again

<details><summary>Hint</summary>

`k -n exercise-30 edit cm nginx-tls-conf` — the line is `ssl_protocols TLSv1.3;`.

For the restart, `kubectl rollout restart deploy/secure-app` is the clean way. It adds a timestamp
annotation to the pod template, which is enough to trigger a new ReplicaSet.

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-30 get cm nginx-tls-conf -o yaml > /tmp/cm.yaml
sed -i 's/ssl_protocols TLSv1.3;/ssl_protocols TLSv1.2 TLSv1.3;/' /tmp/cm.yaml
k apply -f /tmp/cm.yaml
k -n exercise-30 rollout restart deploy/secure-app
k -n exercise-30 rollout status deploy/secure-app
```{{exec}}

</details>
