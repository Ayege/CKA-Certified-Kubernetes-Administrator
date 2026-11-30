## 26 — cri-dockerd Runtime Switch

**This is the most invasive scenario in the set.** You will take `node01` out of service, change its
container runtime, and bring it back. Expect it to take 15–20 minutes and expect at least one retry.

Docker does not implement the CRI. `cri-dockerd` is the shim that sits between the kubelet and the
Docker daemon — it exists because in-tree dockershim was removed in 1.24.

A safety valve is installed at `/opt/restore-containerd.sh`. If you wedge the node beyond repair:

```plain
bash /opt/restore-containerd.sh
```{{copy}}

That reverts node01 to containerd so you can start over.
