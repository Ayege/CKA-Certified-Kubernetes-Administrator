## Task

Docker and cri-dockerd are running on `node01`, but the kubelet still talks to containerd. Switch it
over and put the node back into service.

1. On **`node01`**, change the kubelet's container runtime endpoint to
   `unix:///run/cri-dockerd.sock`, then restart the kubelet.
2. From the **controlplane**, wait until `node01` is `Ready` again.
3. Uncordon `node01`.
4. Confirm the node's reported container runtime is Docker, not containerd.

If the node will not come back, run `bash /opt/restore-containerd.sh` on the controlplane to revert,
then try again.

<details><summary>What the checker verifies</summary>

- `/var/lib/kubelet/kubeadm-flags.env` on node01 has a `--container-runtime-endpoint` that points
  at `cri-dockerd.sock`.
- The kubelet service is active on node01.
- `node01` reports `Ready=True` (it waits up to about 2 minutes).
- `node01` is uncordoned (`spec.unschedulable` is empty).
- `node01`'s `status.nodeInfo.containerRuntimeVersion` contains `docker`.
- Both nodes are `Ready`.

</details>

<details><summary>Hint</summary>

- On kubeadm clusters the kubelet's extra flags live in `/var/lib/kubelet/kubeadm-flags.env`. Look
  for `--container-runtime-endpoint` there.
- After changing it: `systemctl daemon-reload` and `systemctl restart kubelet`.
- To check the runtime from the controlplane:
  `k get node node01 -o jsonpath='{.status.nodeInfo.containerRuntimeVersion}'`
- Docs: [Migrate Docker Engine nodes from dockershim to cri-dockerd](https://kubernetes.io/docs/tasks/administer-cluster/migrating-from-dockershim/migrate-dockershim-dockerd/), [Container Runtimes](https://kubernetes.io/docs/setup/production-environment/container-runtimes/).

</details>

<details><summary>Solution</summary>

From the **controlplane**. This edits node01 over ssh, so you do not need to switch shells:

```plain
ssh node01 'sed -i "s|--container-runtime-endpoint=[^ \"]*|--container-runtime-endpoint=unix:///run/cri-dockerd.sock|" /var/lib/kubelet/kubeadm-flags.env
cat /var/lib/kubelet/kubeadm-flags.env
systemctl daemon-reload
systemctl restart kubelet'
```{{exec}}

Still on the **controlplane**, wait for Ready, then uncordon:

```plain
k wait --for=condition=Ready node/node01 --timeout=180s
k uncordon node01
k get node node01 -o wide
```{{exec}}

**Why this works**

- kubeadm writes node-specific kubelet flags to `kubeadm-flags.env`, and the kubelet's systemd
  drop-in loads it through `$KUBELET_KUBEADM_ARGS`. `--container-runtime-endpoint` is the one setting
  that decides which CRI socket the kubelet dials.
- The `sed` replaces only the value after `=`, so any other flags on the line are kept.
- `daemon-reload` and a kubelet restart are needed because the kubelet reads its flags only at
  startup.
- When the kubelet comes up on the new socket, it re-registers and reports a new
  `containerRuntimeVersion` (`docker://...`). The existing pods on that node were started by
  containerd, so the kubelet recreates them under Docker.
- `drain` left the node cordoned. `uncordon` makes it schedulable again. Being Ready and being
  schedulable are separate things.

**Common mistakes**

- Editing `/var/lib/kubelet/config.yaml` instead. In this kubeadm setup the endpoint is in
  `kubeadm-flags.env`, and a change in the wrong file has no effect.
- Restarting the kubelet without `daemon-reload` after editing unit files. Usually harmless here,
  but a habit worth having.
- Forgetting `uncordon`. The node is Ready, but the checker fails on `node01 is uncordoned`.
- Waiting with `k get nodes -w`. It never exits on its own, so commands chained after it never run.
  Use `k wait` instead.

**Check it yourself**

```plain
k get node node01 -o jsonpath='{.status.nodeInfo.containerRuntimeVersion}{"\n"}'
k get nodes -o wide
ssh node01 'crictl --runtime-endpoint unix:///run/cri-dockerd.sock ps | head'
```{{exec}}

</details>
