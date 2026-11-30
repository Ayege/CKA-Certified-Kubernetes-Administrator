## Task

Users report that `kubectl` has stopped working on this cluster: every command fails with a
connection error. Find out why and fix it on the controlplane node.

1. Restore the cluster so that `kubectl get nodes` and `kubectl get pods -A` work again.
2. Fix the actual misconfiguration. Do not copy back a backup file.
3. Do not rebuild the cluster and do not run `kubeadm reset`.

<details><summary>What the checker verifies</summary>

- `/etc/kubernetes/manifests/kube-apiserver.yaml` still exists.
- The API server's `--etcd-servers` no longer contains the bogus endpoint, does not use port `2380`
  (the peer port), and is an `https://...:2379` URL.
- Every endpoint in `--etcd-servers` is one that etcd actually serves, per `--listen-client-urls` in
  `/etc/kubernetes/manifests/etcd.yaml`.
- The API server answers `/readyz` (it waits up to about 90 seconds).
- `kubectl get nodes` and `kubectl get pods -A` both work.
- At least one node is `Ready`.
- The etcd static pod is visible in `kube-system`.

</details>

<details><summary>Hint 1 — where do I even look?</summary>

`kubectl` is dead, so ask the container runtime directly:

```plain
crictl ps -a | grep -E 'apiserver|etcd'
crictl logs $(crictl ps -a --name kube-apiserver -q | head -1) 2>&1 | tail -20
```{{copy}}

Or read what the kubelet is complaining about:

```plain
journalctl -u kubelet --no-pager | tail -40
```{{copy}}

Docs: [Debugging Kubernetes nodes with crictl](https://kubernetes.io/docs/tasks/debug/debug-cluster/crictl/),
[Troubleshooting Clusters](https://kubernetes.io/docs/tasks/debug/debug-cluster/).

</details>

<details><summary>Hint 2 — narrowing it down</summary>

If the API server logs talk about failing to connect to etcd, compare what the API server is told
to dial with what etcd actually listens on:

```plain
grep etcd-servers /etc/kubernetes/manifests/kube-apiserver.yaml
grep listen-client-urls /etc/kubernetes/manifests/etcd.yaml
```{{copy}}

etcd serves clients on **2379**. 2380 is the peer port, used between etcd members.

Docs: [Operating etcd clusters for Kubernetes](https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/),
[kube-apiserver reference](https://kubernetes.io/docs/reference/command-line-tools-reference/kube-apiserver/).

</details>

<details><summary>Solution</summary>

On the **controlplane**:

```plain
grep etcd-servers /etc/kubernetes/manifests/kube-apiserver.yaml
grep listen-client-urls /etc/kubernetes/manifests/etcd.yaml
sed -i 's|--etcd-servers=\S*|--etcd-servers=https://127.0.0.1:2379|' /etc/kubernetes/manifests/kube-apiserver.yaml
grep etcd-servers /etc/kubernetes/manifests/kube-apiserver.yaml
```{{exec}}

The kubelet notices the changed manifest and recreates the API server pod. Wait for it to come back
(up to about a minute):

```plain
for i in $(seq 1 30); do kubectl get nodes >/dev/null 2>&1 && break; sleep 3; done
kubectl get nodes
```{{exec}}

If nothing has happened after a minute, run `systemctl restart kubelet` and wait again.

**Why this works**

- The API server stores nothing itself. Every read and write goes to etcd at the address in
  `--etcd-servers`. Setup pointed it at `https://10.31.4.9:2381`, an address where nothing listens,
  so the API server fails its startup checks, exits, and the kubelet restarts it in a loop.
- `crictl ps -a` shows the `kube-apiserver` container repeatedly `Exited`. Its logs show
  `connection refused` / `context deadline exceeded` dialling that address, which points straight at
  the etcd flag.
- The correct value was never a guess. etcd's own manifest lists where it serves clients in
  `--listen-client-urls` (it includes `https://127.0.0.1:2379`, as well as the node IP). Either
  works, because both are in that list. 127.0.0.1 is what kubeadm uses by default.
- Static pods are managed by the kubelet watching `/etc/kubernetes/manifests/`. Editing the file
  **is** the deploy: there is no `kubectl apply` for them, and you could not run one anyway.

**Common mistakes**

- Switching to port `2380`. That is the peer port, so the API server still cannot talk to etcd as a
  client.
- Using `http://` instead of `https://`. kubeadm's etcd only accepts TLS clients.
- Saving a backup copy of the manifest **inside** `/etc/kubernetes/manifests/`. The kubelet tries to
  run every file in that directory, so you get a second, conflicting API server. Keep backups
  elsewhere, for example `/root`.
- Waiting for `kubectl` to come back before checking `crictl`. If the container is still exiting,
  read its newest logs again: there may be a typo in your edit.

**Check it yourself**

```plain
crictl ps --name kube-apiserver
kubectl get --raw=/readyz; echo
kubectl get pods -n kube-system
```{{exec}}

</details>
