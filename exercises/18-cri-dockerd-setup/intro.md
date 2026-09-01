## 18 — Container Runtime Prerequisites

Before any container runtime works, the node needs two kernel modules and three sysctls. Every
kubeadm install guide starts here, and questions about a node that will not join usually end here.

- `overlay` — the union filesystem images are layered with
- `br_netfilter` — makes bridged traffic visible to iptables, which is how Service routing works

Work on **node01** for this one:

```plain
ssh node01
```{{exec}}
