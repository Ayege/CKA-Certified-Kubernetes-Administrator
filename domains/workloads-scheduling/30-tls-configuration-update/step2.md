## Task

Verify from inside the cluster that the service now accepts **both** TLS versions.

Run a client pod and test each explicitly:

- a TLSv1.2 handshake must succeed
- a TLSv1.3 handshake must still succeed

Leave a ConfigMap `tls-report` in `exercise-30` recording the result, with keys `tls12` and `tls13`,
each set to `ok`.

<details><summary>Hint</summary>

```plain
k -n exercise-30 run tlsclient --image=alpine/openssl --restart=Never -it --rm -- \
  s_client -connect secure-app:8443 -tls1_2 -brief
```{{copy}}

`-brief` prints the negotiated protocol and exits. Look for `Protocol version: TLSv1.2`.

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-30 run tls12 --image=alpine/openssl --restart=Never -it --rm -- \
  s_client -connect secure-app:8443 -tls1_2 -brief 2>&1 | head -20
k -n exercise-30 run tls13 --image=alpine/openssl --restart=Never -it --rm -- \
  s_client -connect secure-app:8443 -tls1_3 -brief 2>&1 | head -20

k -n exercise-30 create cm tls-report --from-literal=tls12=ok --from-literal=tls13=ok
```{{exec}}

</details>
