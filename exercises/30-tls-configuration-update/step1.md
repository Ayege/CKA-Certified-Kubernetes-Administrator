## Task

A legacy client cannot connect because `secure-app` only speaks TLSv1.3. Enable TLSv1.2 as well,
without dropping 1.3, and make sure the running pods actually use the new config.

All objects are in namespace `exercise-30` and already exist.

1. Edit ConfigMap `nginx-tls-conf` so the `ssl_protocols` line in its `default.conf` key allows
   **both** `TLSv1.2` and `TLSv1.3`, and nothing older.
2. Trigger a rollout of deployment `secure-app` so new pods start with the updated config.
3. Confirm the deployment is available again.

<details><summary>What the checker verifies</summary>

- ConfigMap `exercise-30/nginx-tls-conf` exists.
- Its `ssl_protocols` line contains `TLSv1.2`.
- It still contains `TLSv1.3`.
- It does **not** enable `TLSv1.1` or `SSLv3`.
- Deployment `secure-app` has been rolled at least once (`metadata.generation` > 1).
- The deployment has at least 1 available replica.
- The running pod's `/etc/nginx/conf.d/default.conf` contains `TLSv1.2`.

</details>

<details><summary>Hint</summary>

- `k -n exercise-30 edit cm nginx-tls-conf`. The line to change is `ssl_protocols TLSv1.3;`. In
  nginx, protocols are separated by spaces.
- Use `kubectl rollout restart deploy/<name>` to restart the pods. It changes the pod template,
  which creates a new ReplicaSet.
- Docs: [ConfigMaps — mounted ConfigMaps are updated automatically](https://kubernetes.io/docs/concepts/configuration/configmap/#mounted-configmaps-are-updated-automatically),
  [kubectl rollout restart](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_rollout/kubectl_rollout_restart/).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-30 get cm nginx-tls-conf -o yaml > /tmp/cm.yaml
sed -i 's/ssl_protocols TLSv1.3;/ssl_protocols TLSv1.2 TLSv1.3;/' /tmp/cm.yaml
k apply -f /tmp/cm.yaml
k -n exercise-30 rollout restart deploy/secure-app
k -n exercise-30 rollout status deploy/secure-app
```{{exec}}

**Why this works**

- Exporting to a file, editing and re-applying is the same change `k edit` makes, but it is
  repeatable and leaves a copy you can inspect. `k edit` is equally valid.
- `ssl_protocols TLSv1.2 TLSv1.3;` is a space-separated allow-list. Adding 1.2 keeps 1.3.
- The kubelet eventually syncs the mounted file in the existing pod, but nginx only parses its
  config at startup. Without a restart it keeps serving TLSv1.3 only.
- `rollout restart` adds a `kubectl.kubernetes.io/restartedAt` annotation to the pod template. Any
  template change creates a new ReplicaSet and does a rolling replacement, with no downtime, and it
  stays in `rollout history`. The template change also bumps `metadata.generation`, which is what
  the checker reads.
- New pods mount the ConfigMap as it is at start time, so they get the 1.2 line immediately.

**Common mistakes**

- Editing the ConfigMap and stopping there. The checker reports "deployment has never been rolled",
  and a TLSv1.2 client still fails.
- Deleting the pod by hand instead. It works, but it does not bump the deployment's generation, so
  the checker still fails, and on a multi-replica app it causes needless disruption.
- Writing `TLSv1.2,TLSv1.3` with a comma. nginx rejects it, the new pod crash-loops, and
  `rollout status` hangs.
- Adding `TLSv1.1` "for compatibility". The task asked for 1.2 and 1.3 only, and the checker fails
  it.

**Check it yourself**

```plain
k -n exercise-30 get cm nginx-tls-conf -o jsonpath='{.data.default\.conf}' | grep ssl_protocols
k -n exercise-30 exec deploy/secure-app -- grep ssl_protocols /etc/nginx/conf.d/default.conf
k -n exercise-30 rollout history deploy/secure-app
```{{exec}}

</details>
