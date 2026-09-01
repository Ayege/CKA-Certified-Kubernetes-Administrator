## Done

The CKA does not ask you to install cri-dockerd from scratch under time pressure. What it does ask
is where the runtime endpoint is configured and how to inspect it — and now you have changed one,
which is a much stronger memory than reading about it.

Files that decide which runtime a node uses:

- `/var/lib/kubelet/kubeadm-flags.env` — `--container-runtime-endpoint`, the actual setting
- `/etc/crictl.yaml` — what `crictl` talks to, independently of the kubelet
- `/etc/containerd/config.toml` — containerd's own config, including the `SystemdCgroup` setting
  that causes so many "node is Ready then NotReady" loops

A cgroup driver mismatch between the kubelet and the runtime is the single most common cause of a
node that will not stabilise. Both must be `systemd`.
