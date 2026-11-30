## Task

Now `node01`, in the correct order. It must end up `Ready`, schedulable, and on the same version as
the control plane.

<details><summary>Solution</summary>

```plain
k drain node01 --ignore-daemonsets --delete-emptydir-data --force
ssh node01
```{{exec}}

On node01:

```plain
apt-mark unhold kubeadm kubelet kubectl
apt-get update -qq
TARGET=$(apt-cache madison kubeadm | awk '{print $3}' | sort -V | tail -1)
apt-get install -y kubeadm=$TARGET
kubeadm upgrade node
apt-get install -y kubelet=$TARGET kubectl=$TARGET
apt-mark hold kubeadm kubelet kubectl
systemctl daemon-reload && systemctl restart kubelet
exit
```{{copy}}

Back on the control plane:

```plain
k uncordon node01
k get nodes
```{{exec}}

</details>
