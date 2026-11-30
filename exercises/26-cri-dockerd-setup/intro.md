## 26 — cri-dockerd Runtime Switch

**This is the most invasive scenario in the set.** You will take `node01` out of service, change
its container runtime from containerd to Docker, and bring it back. Expect 15–20 minutes and at
least one retry.

The kubelet never talks to a container engine directly. It speaks the **Container Runtime
Interface (CRI)** over a Unix socket. containerd implements CRI natively; Docker does not.
`cri-dockerd` is the shim that translates CRI calls into Docker API calls. It exists because the
built-in "dockershim" was removed from Kubernetes in 1.24. The exam does not expect you to build this
from scratch, but it does expect you to know **where a node's runtime endpoint is configured** and
how to inspect it with `crictl`. Changing one yourself is the fastest way to learn that.

**What you will do**

1. Drain `node01`, then install Docker and `cri-dockerd` on it.
2. Point node01's kubelet at the cri-dockerd socket, bring the node back to `Ready`, and uncordon it.

The terminal waits until setup has finished. Setup installs a safety valve at
`/opt/restore-containerd.sh`. If you wedge the node beyond repair, run it on the control plane:

```plain
bash /opt/restore-containerd.sh
```{{copy}}

That reverts node01 to containerd and uncordons it, so you can start over.

This scenario needs outbound internet (apt packages and a GitHub release download).
