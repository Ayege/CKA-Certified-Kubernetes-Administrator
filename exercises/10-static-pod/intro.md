## 10 — Static Pod

A static pod is managed directly by a node's **kubelet**, not by the API server or any controller.
The kubelet watches a directory and runs every pod manifest it finds there. The API server only
shows a read-only **mirror pod**, whose name has the node name appended: `static-web` on `node01`
appears as `static-web-node01`.

That one fact drives the whole exercise. You create a static pod with a file, you remove it by
deleting the file, and `kubectl delete` in between achieves nothing. It's also how kubeadm runs the
control plane itself (`/etc/kubernetes/manifests` on controlplane), so it shows up again in
troubleshooting questions.

The directory is set by `staticPodPath` in `/var/lib/kubelet/config.yaml` on each node.

**What you will do**

1. Create a static pod on `node01` (via `ssh node01`) and see its mirror from controlplane
2. Try to delete it with kubectl, then remove it properly

The terminal waits until setup finishes. Nothing is pre-created. Both nodes are just made Ready.
Your terminal starts on **controlplane**.
