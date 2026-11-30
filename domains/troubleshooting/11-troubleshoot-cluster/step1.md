## Task

Return `node01` to `Ready`. Everything else must stay healthy.

<details><summary>Hint 1</summary>

`kubectl describe node node01` gives conditions, not causes. The cause is on the node:

```plain
ssh node01
systemctl status kubelet
journalctl -u kubelet --no-pager | tail -40
```{{copy}}

</details>

<details><summary>Hint 2</summary>

The log shows repeated failures reaching the API server. Look hard at the **port** in the error,
then at what the kubelet is configured to dial:

```plain
grep server: /etc/kubernetes/kubelet.conf
```{{copy}}

Compare with `grep server: /etc/kubernetes/admin.conf` on the control plane.

</details>

<details><summary>Solution</summary>

```plain
ssh node01 'sed -i "s|:6553|:6443|g" /etc/kubernetes/kubelet.conf && systemctl restart kubelet'
k get nodes -w
```{{exec}}

</details>
