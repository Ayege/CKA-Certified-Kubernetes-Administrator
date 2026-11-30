## 29 — Broken Cluster: API Server Cannot Reach etcd

The control plane on a kubeadm cluster is a set of **static pods**: the kubelet runs them directly
from YAML files in `/etc/kubernetes/manifests/`, with no API server involved. That matters when the
API server itself is down. `kubectl` cannot help you, and the only way in is through the node: the
container runtime (`crictl`), the kubelet's logs (`journalctl`), and the manifest files.

This is the class of failure where most candidates' reflexes stop working. The ones who pass go
straight to the node. It is also among the highest-value troubleshooting questions on the exam.

**What you will do**

1. Diagnose why the API server will not stay up, without `kubectl`, and fix the misconfiguration.

The terminal waits until setup has finished. Setup **breaks the control plane on purpose**. If
`kubectl get nodes` still answers when you start, give it another 20–40 seconds: the API server takes
a moment to fall over. When `kubectl` starts failing with a connection error, the scenario is ready.

Your toolkit: `crictl`, `journalctl -u kubelet`, and `/etc/kubernetes/manifests/`.

**Do not** simply restore a backup if you find one. Fix the misconfiguration and be able to say what
it was.
