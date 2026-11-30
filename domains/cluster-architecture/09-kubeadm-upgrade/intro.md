## 09 — kubeadm Upgrade

This is the highest-value Cluster Architecture question, and the one people rush. The cluster has
two nodes: `controlplane` (where your terminal starts) and `node01` (reach it with `ssh node01`).

**The order is not optional:**

```
controlplane: unhold → kubeadm pkg → upgrade plan → upgrade apply → drain → kubelet+kubectl pkg → restart kubelet → uncordon
node01:       drain (from controlplane) → kubeadm pkg → upgrade node → kubelet+kubectl pkg → restart kubelet → uncordon (from controlplane)
```

`kubeadm upgrade apply` runs **only on the control plane**. Workers get `kubeadm upgrade node`.
Mixing them up is a common way to lose the whole question.

**What you will do**

1. Upgrade `controlplane` to the next available patch release
2. Upgrade `node01` to the same version

The terminal waits until setup finishes. Setup records your starting version in
`/opt/.start-version` and refreshes the apt index. The target is **the next patch release
available in this cluster's package repo**. Don't hardcode a version from a blog post. Find the real one:

```plain
kubeadm version -o short
apt-cache madison kubeadm | head -20
```{{copy}}

This scenario needs outbound internet for `apt`.
