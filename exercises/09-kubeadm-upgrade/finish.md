## Done

**Takeaways**

- The order: **unhold → kubeadm → plan/apply (or `upgrade node`) → drain → kubelet + kubectl →
  daemon-reload + restart → uncordon → hold**.
- `kubeadm upgrade apply vX.Y.Z` runs on the control plane only. Workers use `kubeadm upgrade node`.
- kubeadm upgrades the static pods. `k get nodes` reports the **kubelet** version, which only
  changes after you upgrade and restart the kubelet package.
- `kubeadm upgrade plan` is free information. Read it before you apply anything.
- Things that reliably cost marks: forgetting `apt-mark unhold`, forgetting `systemctl
  daemon-reload`, and forgetting to uncordon at the end.

**Fast at exam time**

```plain
apt-mark unhold kubeadm kubelet kubectl && apt-get update
apt-cache madison kubeadm | head
apt-get install -y kubeadm=VERSION && kubeadm upgrade plan
```{{copy}}

**Docs**

- [Upgrading kubeadm clusters](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/)
- [Upgrading Linux nodes](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/upgrading-linux-nodes/)
- [Changing the Kubernetes package repository](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/change-package-repository/)
- [Version Skew Policy](https://kubernetes.io/releases/version-skew-policy/)
- [Safely Drain a Node](https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/)
