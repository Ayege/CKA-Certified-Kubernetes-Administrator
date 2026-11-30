## Task

1. Point node01's kubelet at `unix:///run/cri-dockerd.sock` and restart it
2. Bring `node01` back to `Ready`
3. Uncordon it
4. Confirm the node's reported container runtime is Docker, not containerd

<details><summary>Hint</summary>

kubeadm keeps the kubelet's flags in `/var/lib/kubelet/kubeadm-flags.env`. Change
`--container-runtime-endpoint` there, `systemctl daemon-reload`, restart.

Verify from the control plane:

```plain
k get node node01 -o jsonpath='{.status.nodeInfo.containerRuntimeVersion}'
```{{copy}}

</details>

<details><summary>Solution</summary>

```plain
ssh node01 'sed -i "s|--container-runtime-endpoint=[^ \"]*|--container-runtime-endpoint=unix:///run/cri-dockerd.sock|" /var/lib/kubelet/kubeadm-flags.env
cat /var/lib/kubelet/kubeadm-flags.env
systemctl daemon-reload
systemctl restart kubelet'
```{{exec}}

Then back on the control plane:

```plain
k get nodes -w
k uncordon node01
k get node node01 -o wide
```{{exec}}

</details>
