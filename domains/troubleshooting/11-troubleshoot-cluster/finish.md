## Done

**Takeaways**

- The diagnostic order, which matters more than this particular fault:
  1. `k get nodes`: **which** node.
  2. `k describe node <n>`: **what** condition (almost never why).
  3. `ssh <node>`, then `journalctl -u kubelet`: **why**.
- `systemctl is-active` returning `active` means the process started. It says nothing about whether
  it's succeeding. A kubelet that can't reach the API server runs forever, logging failures.
- After changing kubelet configuration, restart the kubelet. Do `systemctl daemon-reload` first if
  you changed a unit file or drop-in.
- Node files worth knowing by name: `/etc/kubernetes/kubelet.conf` (kubeconfig: which API server,
  which credentials), `/var/lib/kubelet/config.yaml` (kubelet settings), `/var/lib/kubelet/pki/`
  (its certificates), `/etc/systemd/system/kubelet.service.d/` (flags).

**Fast at exam time**

```plain
ssh NODE 'journalctl -u kubelet --no-pager | tail -30'
ssh NODE 'grep server: /etc/kubernetes/kubelet.conf'
ssh NODE 'systemctl restart kubelet'
```{{copy}}

**Docs**

- [Troubleshooting Clusters](https://kubernetes.io/docs/tasks/debug/debug-cluster/)
- [Ports and Protocols](https://kubernetes.io/docs/reference/networking/ports-and-protocols/)
- [Set Kubelet Parameters Via A Configuration File](https://kubernetes.io/docs/tasks/administer-cluster/kubelet-config-file/)
- [Nodes — Node status](https://kubernetes.io/docs/concepts/architecture/nodes/#node-status)
