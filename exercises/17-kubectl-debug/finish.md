## Done

**Takeaways**

- Ephemeral containers let you add tools to a running pod without restarting it, which is the
  answer for distroless images and failures that vanish on restart.
- `--target=<container>` shares the process namespace. Without it you see only your own processes.
- `k debug node/<node>` is SSH through the API: host namespaces plus the host filesystem at
  `/host`. `chroot /host` to use the node's own tools.
- Cleanup is manual. Ephemeral containers stay in the pod spec for the life of the pod, and
  `node-debugger-*` pods stay until you delete them.

**Fastest exam commands**

```plain
k debug -it <pod> --image=busybox:1.36 --target=<container> -- sh
k debug <pod> -it --copy-to=<pod>-debug --container=<container> -- sh
k debug node/<node> -it --image=busybox:1.36 -- chroot /host bash
k get pods -A | grep node-debugger   # then k -n <ns> delete pod <name>
```{{copy}}

**Docs**

- [Debug Running Pods](https://kubernetes.io/docs/tasks/debug/debug-application/debug-running-pod/)
- [Ephemeral Containers](https://kubernetes.io/docs/concepts/workloads/pods/ephemeral-containers/)
- [Debugging Kubernetes Nodes With Kubectl](https://kubernetes.io/docs/tasks/debug/debug-cluster/kubectl-node-debug/)
