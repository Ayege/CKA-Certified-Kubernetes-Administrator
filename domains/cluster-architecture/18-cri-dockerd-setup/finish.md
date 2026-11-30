## Done

**Takeaways**

- Runtime prerequisites: the modules `overlay` and `br_netfilter` (in `/etc/modules-load.d/`), plus
  `bridge-nf-call-iptables`, `bridge-nf-call-ip6tables` and `ip_forward` = 1 (in `/etc/sysctl.d/`).
  Load the modules first, then `sysctl --system`.
- "Now" vs "persistent" are two separate actions: `modprobe` / `sysctl --system` for now, and files
  in `*.d/` directories for boot. Exam tasks usually want both.
- The kubelet's runtime endpoint is in `/var/lib/kubelet/kubeadm-flags.env` or
  `/var/lib/kubelet/config.yaml`. That is the source of truth, not any guide.
- Configure `/etc/crictl.yaml` *before* you need it. `crictl` is how you inspect containers when
  the API server is down.

Sockets worth recognising on sight:

| runtime | endpoint |
|---|---|
| containerd | `unix:///run/containerd/containerd.sock` |
| CRI-O | `unix:///run/crio/crio.sock` |
| cri-dockerd | `unix:///run/cri-dockerd.sock` |

**Fastest exam commands**

```plain
modprobe overlay && modprobe br_netfilter
sysctl --system
grep -r -i runtime-endpoint /var/lib/kubelet/kubeadm-flags.env /var/lib/kubelet/config.yaml
crictl config --set runtime-endpoint=unix:///run/containerd/containerd.sock
crictl ps -a ; crictl logs <container-id>
```{{copy}}

**Docs**

- [Container Runtimes](https://kubernetes.io/docs/setup/production-environment/container-runtimes/)
- [Debugging Kubernetes nodes with crictl](https://kubernetes.io/docs/tasks/debug/debug-cluster/crictl/)
- [Find Out What Container Runtime is Used on a Node](https://kubernetes.io/docs/tasks/administer-cluster/migrating-from-dockershim/find-out-runtime-you-use/)
