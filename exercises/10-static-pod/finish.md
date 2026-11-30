## Done

**Takeaways**

- Static pods are run by the kubelet from files in `staticPodPath`, usually
  `/etc/kubernetes/manifests`. Always confirm it in `/var/lib/kubelet/config.yaml`.
- The API server shows a read-only mirror named `<pod>-<node>`, owned by the Node.
- You can't apply, patch or delete a static pod through the API. Edit or remove the file, and the
  kubelet acts within about 20 seconds.
- The kubeadm control plane (apiserver, etcd, scheduler, controller-manager) runs as static pods,
  which is how it can start before an API server exists. Broken control-plane questions are fixed
  by editing those manifests.

**Fast at exam time**

```plain
ssh NODE 'grep staticPodPath /var/lib/kubelet/config.yaml'
k run NAME --image=IMG $do > /tmp/pod.yaml    # then copy into the static pod directory on NODE
```{{copy}}

**Docs**

- [Create static Pods](https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/)
- [Set Kubelet Parameters Via A Configuration File](https://kubernetes.io/docs/tasks/administer-cluster/kubelet-config-file/)
- [Pods — Static Pods](https://kubernetes.io/docs/concepts/workloads/pods/#static-pods)
