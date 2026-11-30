## Task

Upgrade `controlplane` by exactly one patch version.

<details><summary>Hint — finding the target</summary>

```plain
kubeadm version -o short
apt-mark unhold kubeadm kubelet kubectl
apt-cache madison kubeadm | head
```{{copy}}

Pick the next patch up from what you have — for example if you are on `1.34.1-1.1`, target
`1.34.2-1.1`. If no newer patch exists in the repo, the repo needs the next minor's list added
first; check `/etc/apt/sources.list.d/`.

</details>

<details><summary>Solution</summary>

```plain
apt-mark unhold kubeadm kubelet kubectl
apt-get update -qq
TARGET=$(apt-cache madison kubeadm | awk '{print $3}' | sort -V | tail -1)
echo "target: $TARGET"
apt-get install -y kubeadm=$TARGET
kubeadm version -o short
kubeadm upgrade plan
kubeadm upgrade apply -y $(kubeadm version -o short)
apt-get install -y kubelet=$TARGET kubectl=$TARGET
apt-mark hold kubeadm kubelet kubectl
systemctl daemon-reload && systemctl restart kubelet
k get nodes
```{{exec}}

</details>
