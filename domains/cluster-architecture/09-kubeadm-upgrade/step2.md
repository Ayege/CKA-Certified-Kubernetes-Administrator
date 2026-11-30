## Task

Upgrade the worker `node01` to **the same version as the control plane**, in the correct order.

1. From **controlplane**: drain `node01`.
2. On **node01** (`ssh node01`): upgrade the `kubeadm` package, run `kubeadm upgrade node`,
   upgrade `kubelet` and `kubectl`, then restart the kubelet.
3. Back on **controlplane**: uncordon `node01`.
4. `node01` must end up `Ready`, schedulable, and on the same kubelet version as `controlplane`.

<details><summary>What the checker verifies</summary>

- The `node01` kubelet version differs from the recorded starting version
- The `node01` kubelet version equals the `controlplane` kubelet version
- `node01` is `Ready` (it waits about a minute)
- `node01` is not cordoned (`spec.unschedulable` unset)
- `k get pods -A` still works

</details>

<details><summary>Hint</summary>

Use the **exact** package version you installed on the control plane:
`dpkg-query -W -f='${Version}\n' kubeadm` on controlplane prints it. A worker uses
`kubeadm upgrade node`, which takes no version argument and reads the cluster's version.

Docs: [Upgrading Linux nodes](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/upgrading-linux-nodes/).

</details>

<details><summary>Solution</summary>

On **controlplane**: note the target version and drain the worker.

```plain
TARGET=$(dpkg-query -W -f='${Version}' kubeadm); echo "target: $TARGET"
k drain node01 --ignore-daemonsets --delete-emptydir-data --force
```{{exec}}

Run the worker upgrade on **node01** over ssh. Doing it in one non-interactive command keeps
`$TARGET`, which is expanded on controlplane:

```plain
ssh node01 "apt-mark unhold kubeadm kubelet kubectl && apt-get update -qq && \
  apt-get install -y kubeadm=$TARGET && kubeadm upgrade node && \
  apt-get install -y kubelet=$TARGET kubectl=$TARGET && apt-mark hold kubeadm kubelet kubectl && \
  systemctl daemon-reload && systemctl restart kubelet"
```{{exec}}

In the exam you would more likely `ssh node01`, run the same commands one by one, then `exit`.

Back on **controlplane**:

```plain
k uncordon node01
k get nodes
```{{exec}}

**Why this works**

- Draining first moves workloads off `node01` before its kubelet restarts.
- `kubeadm upgrade node` on a worker refreshes the local kubelet configuration from the cluster.
  It has no control-plane components to upgrade.
- Upgrading and restarting the kubelet is what changes the version the node reports, so this is
  what makes it match `controlplane`.
- `uncordon` is the last step. Without it the node is upgraded but takes no pods.

**Common mistakes**

- Running `kubeadm upgrade apply` on `node01`. It fails, because workers have no control plane to
  upgrade.
- Installing a different version on the worker (for example "latest"). The versions no longer match
  and the second check fails.
- Running `k uncordon` inside the node01 ssh session. node01 has no admin kubeconfig, so do it from
  controlplane.
- Forgetting to uncordon. Everything else passes and the schedulable check fails.

**Check it yourself**

```plain
k get nodes -o wide
```{{exec}}

</details>
