## Done — and this is the one to internalise

**Takeaways**

- When `kubectl` is broken, go to the node. The control plane is static pods, and the kubelet keeps
  running them without the API server.
- **Find the source of truth before you change a value.** The correct etcd endpoint was in
  `etcd.yaml` under `--listen-client-urls` the whole time.
- etcd client port **2379**, peer port **2380**, always over `https://` on kubeadm clusters.
- Static pods cannot be applied, patched or deleted through the API. Edit the file in
  `/etc/kubernetes/manifests/`, and the kubelet recreates the pod within about 20 seconds.
- Never leave extra YAML files in the manifests directory. The kubelet runs every one of them.

**Your toolkit when the API server is down**

| you would normally run | when the API server is down |
|---|---|
| `k get pods -n kube-system` | `crictl ps -a` |
| `k logs <pod>` | `crictl logs <container-id>` |
| `k describe pod` | `journalctl -u kubelet` |
| `k apply -f` | edit `/etc/kubernetes/manifests/*.yaml` in place |

**Fastest exam-time commands**

```plain
crictl ps -a | grep -E 'apiserver|etcd|controller|scheduler'
crictl logs $(crictl ps -a --name kube-apiserver -q | head -1) 2>&1 | tail -20
journalctl -u kubelet --no-pager | tail -40
```{{copy}}

**Docs**

- [Troubleshooting Clusters](https://kubernetes.io/docs/tasks/debug/debug-cluster/)
- [Debugging Kubernetes nodes with crictl](https://kubernetes.io/docs/tasks/debug/debug-cluster/crictl/)
- [Operating etcd clusters for Kubernetes](https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/)
- [Create static Pods](https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/)
- [kube-apiserver reference](https://kubernetes.io/docs/reference/command-line-tools-reference/kube-apiserver/)
