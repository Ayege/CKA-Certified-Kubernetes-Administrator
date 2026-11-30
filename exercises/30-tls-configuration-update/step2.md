## Task

Prove the change from a client's point of view, the way you would before telling the legacy team
it is fixed.

1. From a temporary client pod in namespace `exercise-30` (image `alpine/openssl`), connect to
   `secure-app:8443` and confirm:
   - a **TLSv1.2** handshake succeeds
   - a **TLSv1.3** handshake still succeeds
2. Record the result in a ConfigMap named `tls-report` in `exercise-30` with two keys, `tls12` and
   `tls13`, each set to `ok`.

<details><summary>What the checker verifies</summary>

- ConfigMap `exercise-30/tls-report` exists.
- Key `tls12` equals `ok`.
- Key `tls13` equals `ok`.
- It then runs its own `alpine/openssl` pod and independently checks that a TLSv1.2 handshake and a
  TLSv1.3 handshake to `secure-app:8443` both succeed. Writing `ok` without the service actually
  working still fails.

</details>

<details><summary>Hint</summary>

- `k run <name> --image=alpine/openssl --restart=Never --rm -i -- s_client -connect secure-app:8443 -tls1_2 -brief`.
  The image's entrypoint is `openssl`, so the arguments start at `s_client`.
- `-brief` prints a short summary. Look for `Protocol version: TLSv1.2`.
- `k create cm <name> --from-literal=key=value` (repeat `--from-literal` for each key).
- Docs: [Configure a Pod to Use a ConfigMap](https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/),
  [TLS Secrets](https://kubernetes.io/docs/concepts/configuration/secret/#tls-secrets).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-30 run tls12 --image=alpine/openssl --restart=Never --rm -i -- \
  s_client -connect secure-app:8443 -tls1_2 -brief </dev/null 2>&1 | grep -i 'protocol'
k -n exercise-30 run tls13 --image=alpine/openssl --restart=Never --rm -i -- \
  s_client -connect secure-app:8443 -tls1_3 -brief </dev/null 2>&1 | grep -i 'protocol'

k -n exercise-30 create cm tls-report --from-literal=tls12=ok --from-literal=tls13=ok \
  --dry-run=client -o yaml | k apply -f -
```{{exec}}

You should see `Protocol version: TLSv1.2` and `Protocol version: TLSv1.3`.

**Why this works**

- Running the client **inside** the cluster tests the real path: Service DNS name, ClusterIP and
  the pod's port 8443. `secure-app` resolves because the client pod is in the same namespace.
- `-tls1_2` / `-tls1_3` force a single protocol version, so success proves the server allows that
  exact version. Without the flag, openssl negotiates the highest version and proves nothing about
  1.2.
- `--rm -i` streams the output and deletes the pod afterwards. `</dev/null` closes stdin so
  `s_client` exits after the handshake instead of waiting for input.
- The certificate is self-signed, so `s_client` reports a verification error. That does not matter:
  the handshake and protocol negotiation still complete, and that is what you are testing.
- `create ... --dry-run=client -o yaml | k apply -f -` creates the ConfigMap, or updates it if you
  run it again.

**Common mistakes**

- Testing without `-tls1_2`. You only ever see TLSv1.3 and have not proved anything.
- Testing from the controlplane against the pod IP while the step-1 rollout is still in progress.
  You may hit an old pod.
- Using `-it` and piping into `grep`. The TTY flag mixes up the output. `-i` alone is enough.
- Naming the keys `tls1.2` / `tls1.3`. The checker reads exactly `tls12` and `tls13`.

**Check it yourself**

```plain
k -n exercise-30 get cm tls-report -o jsonpath='{.data}{"\n"}'
k -n exercise-30 get pods
```{{exec}}

No `tls12`/`tls13` client pods should be left behind.

</details>
