## Task

Get a shell on the **node** itself with `kubectl debug`, `chroot` into the real host filesystem, and
check the kubelet's status from there.

Leave the debug pod in place so it can be graded.

<details><summary>Hint</summary>

`k debug node/<name>` creates a privileged pod in the **current namespace** with the host's root
mounted at `/host`. Find the node name with `k get nodes`.

</details>

<details><summary>Solution</summary>

```plain
NODE=$(k get nodes -o jsonpath='{.items[0].metadata.name}')
k -n exercise-17 debug node/$NODE -it --image=busybox:1.36 -- sh
```{{exec}}

Inside:

```plain
chroot /host systemctl status kubelet
ls /host/etc/kubernetes/manifests
exit
```{{copy}}

</details>
