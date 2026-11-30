## Task

SSH access to a node is not always available, but `kubectl` usually is. Get a shell on the **node**
with `kubectl debug`, switch into the host's real filesystem, and check the kubelet.

1. Find the node name with `k get nodes`
2. Run `kubectl debug node/<node>` with image `busybox:1.36` (in namespace `exercise-17`)
3. Inside, `chroot /host` and check `systemctl status kubelet`, then list the static pod manifests
   in `/etc/kubernetes/manifests`
4. Type `exit`, and **leave the debug pod in place** so it can be graded

<details><summary>What the checker verifies</summary>

- A pod whose name starts with `node-debugger-` exists (in any namespace)
- It is scheduled onto a specific node (`spec.nodeName` set)
- It shares the host PID namespace (`hostPID: true`)
- The host's root filesystem `/` is mounted into it as a hostPath volume (the `/host` mount)
- Its container uses a `busybox` image

</details>

<details><summary>Hint</summary>

`k debug node/<name> -it --image=...` creates a pod named `node-debugger-<node>-xxxxx` in the
**current** namespace (so pass `-n`), pinned to that node, with the host's `/` mounted at `/host`.
`--profile=sysadmin` gives the container full privileges, which `systemctl` inside a chroot needs.
Docs: [Debugging Kubernetes Nodes With Kubectl](https://kubernetes.io/docs/tasks/debug/debug-cluster/kubectl-node-debug/).

</details>

<details><summary>Solution</summary>

```plain
NODE=$(k get nodes -o jsonpath='{.items[0].metadata.name}')
k -n exercise-17 debug node/$NODE -it --image=busybox:1.36 --profile=sysadmin -- sh
```{{exec}}

Inside the debug shell:

```plain
chroot /host systemctl status kubelet --no-pager
ls /host/etc/kubernetes/manifests
exit
```{{copy}}

**Why this works**

- `k debug node/...` schedules a pod on exactly that node with `hostPID`, `hostNetwork` and
  `hostIPC`, and mounts the node's `/` at `/host`.
- `chroot /host` makes `/host` the root directory, so `systemctl`, `journalctl` and the node's
  config files behave as if you had SSHed in.
- `--profile=sysadmin` makes the container privileged. Without it, some host commands fail with
  permission errors depending on the kubectl version's default profile.
- The pod is not deleted on exit. That keeps it available for grading, but in real life you clean
  it up.

**Common mistakes**

- Running `systemctl` without `chroot /host`: busybox has no systemd, so you get `not found`.
- Looking for the files at `/etc/kubernetes` instead of `/host/etc/kubernetes` before you chroot.
- Forgetting to clean up afterwards in a real cluster: `node-debugger-*` pods are privileged and stay
  until you delete them.

**Check it yourself**

```plain
k get pods -A -o wide | grep node-debugger
k -n exercise-17 get pods -o custom-columns=NAME:.metadata.name,NODE:.spec.nodeName,HOSTPID:.spec.hostPID
```{{exec}}

</details>
