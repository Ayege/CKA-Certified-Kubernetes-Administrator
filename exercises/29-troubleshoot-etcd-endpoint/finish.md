## Done — and this is the one to internalise

When `kubectl` itself is broken, your whole toolkit changes:

| you would normally run | when the API server is down |
|---|---|
| `k get pods -n kube-system` | `crictl ps -a` |
| `k logs <pod>` | `crictl logs <container-id>` |
| `k describe pod` | `journalctl -u kubelet` |
| `k apply -f` | edit `/etc/kubernetes/manifests/*.yaml` in place |

The habit that saves you: before changing a value, **find the source of truth**. The correct etcd
endpoint was never a guess — it sat in `etcd.yaml` under `--listen-client-urls` the whole time.

Static pods cannot be applied, patched or deleted through the API. Edit the file; the kubelet does
the rest, usually within 20 seconds.
