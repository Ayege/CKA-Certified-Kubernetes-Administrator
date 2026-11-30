## Done

You switched a live node's container runtime and brought it back. The exam will not ask you to
install cri-dockerd under time pressure, but it will ask where the runtime is configured and how
to inspect it.

**Takeaways**

- The kubelet talks to a runtime only through a CRI socket. `--container-runtime-endpoint` in
  `/var/lib/kubelet/kubeadm-flags.env` decides which one.
- Always `drain` before invasive node work and `uncordon` afterwards. Ready does not mean
  schedulable.
- `crictl` is your kubectl when the kubelet or API is unhealthy. `/etc/crictl.yaml` sets its
  default endpoint, separately from the kubelet's.
- containerd's own config is `/etc/containerd/config.toml`. Its `SystemdCgroup = true` must match the
  kubelet's `cgroupDriver: systemd`. A mismatch is the classic "node Ready, then NotReady" loop.

**Fastest exam-time commands**

```plain
k get nodes -o wide                                   # CONTAINER-RUNTIME column
grep container-runtime-endpoint /var/lib/kubelet/kubeadm-flags.env
crictl info | head ; crictl ps -a
```{{copy}}

**Docs**

- [Container Runtimes](https://kubernetes.io/docs/setup/production-environment/container-runtimes/)
- [Migrate Docker Engine nodes from dockershim to cri-dockerd](https://kubernetes.io/docs/tasks/administer-cluster/migrating-from-dockershim/migrate-dockershim-dockerd/)
- [Safely Drain a Node](https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/)
- [Debugging Kubernetes nodes with crictl](https://kubernetes.io/docs/tasks/debug/debug-cluster/crictl/)
