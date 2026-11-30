## 18 — Container Runtime Prerequisites

Before any container runtime (containerd, CRI-O, cri-dockerd) can run Kubernetes pods, the node
needs two kernel modules and three sysctls. Every kubeadm install guide starts here, and exam
questions about "a node that will not join" or "prepare this node for kubeadm" usually come down to
these settings:

- `overlay`: the union filesystem that container image layers are stacked with
- `br_netfilter`: makes traffic crossing a Linux bridge visible to iptables, which is how Service
  routing and NetworkPolicy work
- `net.bridge.bridge-nf-call-iptables`, `net.bridge.bridge-nf-call-ip6tables`, `net.ipv4.ip_forward`:
  let iptables see bridged traffic and let the node route packets between pods

The second half is about the runtime itself: which socket the kubelet talks to, and how to point
`crictl` at it. `crictl` is your main tool when the API server is down.

**What you will do**

1. Load the modules and set the sysctls on `node01`, both immediately and persistently
2. Find the kubelet's container runtime endpoint on `node01` and configure `crictl` to use it

This is a **2-node** scenario. All the work happens on `node01`. You can either open a shell there:

```plain
ssh node01
```{{copy}}

or run commands from `controlplane` as `ssh node01 '<command>'`. The solutions use the second form,
so run them from `controlplane` (type `exit` first if you are on node01). The terminal waits until
setup has finished (both nodes Ready). Nothing else is pre-created.
