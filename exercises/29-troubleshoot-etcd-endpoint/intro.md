## 29 — Broken Cluster: API Server Cannot Reach etcd

**Wait about 45 seconds before starting.** The environment is being broken on purpose. When
`kubectl get nodes` starts failing with a connection error, the scenario is ready.

You will not be able to use `kubectl` to diagnose this. That is the point — this is the class of
failure where every candidate's reflexes stop working, and the ones who pass are the ones who go to
the node.

Your toolkit: `crictl`, `journalctl -u kubelet`, and `/etc/kubernetes/manifests/`.

**Do not** simply restore a backup if you find one. Fix the misconfiguration and be able to say what
it was.
