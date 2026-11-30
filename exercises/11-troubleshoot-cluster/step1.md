## Task

A user reports that new pods never land on one of the nodes. Return `node01` to `Ready`.

1. Find out **why** `node01` is `NotReady`. The fix happens on **node01** (`ssh node01`).
2. Repair it with a minimal change. Don't rebuild or re-join the node.
3. `node01` must report `Ready`, and `controlplane` and the rest of the cluster must stay healthy.

<details><summary>What the checker verifies</summary>

- On node01, `/etc/kubernetes/kubelet.conf` no longer contains the wrong port the setup injected
- On node01, `/etc/kubernetes/kubelet.conf` points at the API server on port `6443`
- The `kubelet` service is active on node01
- `node01` reports `Ready` (it waits about 80 seconds)
- At least one other node (controlplane) is still `Ready`
- `k get pods -A` still works

</details>

<details><summary>Hint 1</summary>

`k describe node node01` shows conditions, not causes. The cause is on the node, in the kubelet's
own logs:

```plain
ssh node01
systemctl status kubelet
journalctl -u kubelet --no-pager | tail -40
```{{copy}}

Docs: [Troubleshooting Clusters](https://kubernetes.io/docs/tasks/debug/debug-cluster/).

</details>

<details><summary>Hint 2</summary>

The log shows repeated failures reaching the API server. Look hard at the **address and port** in
the error, then at what the kubelet is configured to dial:

```plain
grep server: /etc/kubernetes/kubelet.conf
```{{copy}}

Compare it with `grep server: /etc/kubernetes/admin.conf` on controlplane, and with the API server
port listed in [Ports and Protocols](https://kubernetes.io/docs/reference/networking/ports-and-protocols/).

</details>

<details><summary>Solution</summary>

Diagnose from **controlplane**, then fix on **node01**:

```plain
k get nodes
ssh node01 'journalctl -u kubelet --no-pager | tail -5'
ssh node01 'grep server: /etc/kubernetes/kubelet.conf'
grep server: /etc/kubernetes/admin.conf
ssh node01 'sed -i "s|:6553|:6443|g" /etc/kubernetes/kubelet.conf && systemctl restart kubelet'
k get nodes -w
```{{exec}}

Press `Ctrl+C` once `node01` shows `Ready`.

**Why this works**

- `/etc/kubernetes/kubelet.conf` is the kubeconfig the kubelet uses to talk to the API server. Its
  `server:` line was changed to port `6553`, where nothing listens. The kubelet process starts fine,
  but every API call is refused.
- Because the kubelet can't post status updates, the node controller marks the node `NotReady`
  after its grace period (about 40 seconds).
- Restoring `:6443`, the kube-apiserver's secure port, and restarting the kubelet lets it register
  heartbeats again. The node returns to `Ready` within seconds.

**Common mistakes**

- Stopping at `systemctl status kubelet`. It says `active (running)`, which only proves the process
  started.
- Editing `/etc/kubernetes/admin.conf` on controlplane, or `~/.kube/config`. Those configure
  **your** kubectl, not node01's kubelet.
- Editing the file but not restarting the kubelet. It only reads its kubeconfig at start-up.
- Changing the server's IP as well as the port. Fix only what the log points at.

**Check it yourself**

```plain
k get nodes
ssh node01 'systemctl is-active kubelet; grep server: /etc/kubernetes/kubelet.conf'
```{{exec}}

</details>
