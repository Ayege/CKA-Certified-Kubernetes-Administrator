## 09 — kubeadm Upgrade

The highest-value Cluster Architecture question, and the one people rush.

**The order is not optional:**

```
control plane:  kubeadm pkg → upgrade plan → upgrade apply → kubelet+kubectl pkg → restart kubelet
worker:         drain → kubeadm pkg → upgrade node → kubelet+kubectl pkg → restart kubelet → uncordon
```

Note that `kubeadm upgrade apply` runs on the control plane, but `kubeadm upgrade node` runs on
workers. Mixing them up is a common way to lose the whole question.

Your starting version has been recorded. This scenario targets **the next available patch release**
for whatever version this cluster shipped with — do not hardcode a version from a blog post. Find
the real one:

```plain
apt-cache madison kubeadm | head -20
```{{copy}}
