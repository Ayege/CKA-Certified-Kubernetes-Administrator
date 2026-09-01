## Done

Things that reliably cost marks:

- Forgetting `apt-mark unhold` — the install silently keeps the old version and everything after it
  looks inexplicable.
- Running `kubeadm upgrade apply` on a worker. Workers get `kubeadm upgrade node`.
- Forgetting `systemctl daemon-reload` before restarting the kubelet.
- Forgetting to uncordon at the end. The upgrade "worked" and the node still takes no pods.

`kubeadm upgrade plan` is free information. Read it before you apply anything.
