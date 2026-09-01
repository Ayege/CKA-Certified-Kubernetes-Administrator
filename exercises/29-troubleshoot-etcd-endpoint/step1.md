## Task

Restore the cluster so `kubectl get nodes` and `kubectl get pods -A` work again.

Do not rebuild the cluster and do not `kubeadm reset`.

<details><summary>Hint 1 — where do I even look?</summary>

`kubectl` is dead, so use the runtime directly:

```plain
crictl ps -a | grep apiserver
crictl logs $(crictl ps -a --name kube-apiserver -q | head -1) 2>&1 | tail -20
```{{copy}}

Or read what the kubelet is complaining about:

```plain
journalctl -u kubelet --no-pager | tail -40
```{{copy}}

</details>

<details><summary>Hint 2 — narrowing it down</summary>

Compare what the API server is told to dial against what etcd actually listens on:

```plain
grep etcd-servers /etc/kubernetes/manifests/kube-apiserver.yaml
grep listen-client-urls /etc/kubernetes/manifests/etcd.yaml
```{{copy}}

etcd serves clients on **2379**. 2380 is the peer port.

</details>

<details><summary>Solution</summary>

```plain
sed -i 's|--etcd-servers=\S*|--etcd-servers=https://127.0.0.1:2379|' /etc/kubernetes/manifests/kube-apiserver.yaml
```{{exec}}

The kubelet watches that directory and recreates the pod. Give it 15–30 seconds:

```plain
watch crictl ps
```{{exec}}

If nothing happens after a minute, `systemctl restart kubelet`.

</details>
