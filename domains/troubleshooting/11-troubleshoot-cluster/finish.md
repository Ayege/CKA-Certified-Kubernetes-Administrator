## Done

The diagnostic order, which matters more than the specific fault:

1. `k get nodes` — **which** node.
2. `k describe node <n>` — **what condition**, and almost never why.
3. `ssh <node>` → `journalctl -u kubelet` — **why**.

`systemctl is-active` returning `active` means the process started. It says nothing about whether
the process is succeeding. A kubelet that cannot reach the API server runs happily forever, logging
failures into the void.

Node files worth knowing by name: `/etc/kubernetes/kubelet.conf`, `/var/lib/kubelet/config.yaml`,
`/var/lib/kubelet/pki/`.
