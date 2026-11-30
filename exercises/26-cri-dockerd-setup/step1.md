## Task

You are preparing `node01` to run on Docker through the `cri-dockerd` shim. A node must be emptied
before its runtime is touched, and the shim must be running before the kubelet is pointed at it.

1. From the **controlplane**, drain `node01` (it has DaemonSet pods, so allow for those).
2. On **`node01`** (`ssh node01`), install Docker and make sure the `docker` service is running.
3. On `node01`, install the `cri-dockerd` binary.
4. On `node01`, enable and start both systemd units: `cri-docker.socket` and `cri-docker.service`.
5. Confirm the socket exists at `/run/cri-dockerd.sock` and that `crictl` can talk to it.

Do **not** touch the kubelet yet. That is step 2.

<details><summary>What the checker verifies</summary>

- Docker (`docker` or `dockerd`) is installed on node01.
- The `docker` service is active on node01.
- A `cri-dockerd` binary is present on node01 (on `PATH`, `/usr/local/bin` or `/usr/bin`).
- `cri-docker.socket` is active on node01.
- `cri-docker.service` is active on node01.
- A Unix socket exists at `/run/cri-dockerd.sock`.
- `crictl --runtime-endpoint unix:///run/cri-dockerd.sock version` succeeds on node01.

</details>

<details><summary>Hint</summary>

- Drain: `k drain node01 --ignore-daemonsets ...`. Add `--delete-emptydir-data` and `--force` if it
  complains about local data or unmanaged pods.
- Docker on Ubuntu is the `docker.io` apt package. Install Docker first: cri-dockerd starts without
  it but has nothing to talk to.
- cri-dockerd releases are on GitHub under `Mirantis/cri-dockerd`. The `.amd64.tgz` contains only
  the binary. The systemd unit files are in the repo under `packaging/systemd/`.
- Docs: [Container Runtimes — Docker Engine](https://kubernetes.io/docs/setup/production-environment/container-runtimes/#docker), [Safely Drain a Node](https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/).

</details>

<details><summary>Solution</summary>

On the **controlplane**: drain the node, then open a shell on it.

```plain
k drain node01 --ignore-daemonsets --delete-emptydir-data --force
ssh node01
```{{exec}}

On **node01** (your prompt should now say `node01`):

```plain
apt-get update -qq
apt-get install -y docker.io
systemctl enable --now docker

VER=0.3.16
curl -fsSL -o /tmp/cri-dockerd.tgz \
  https://github.com/Mirantis/cri-dockerd/releases/download/v${VER}/cri-dockerd-${VER}.amd64.tgz
tar xzf /tmp/cri-dockerd.tgz -C /tmp
install -m 0755 /tmp/cri-dockerd/cri-dockerd /usr/local/bin/cri-dockerd

curl -fsSL -o /etc/systemd/system/cri-docker.service \
  https://raw.githubusercontent.com/Mirantis/cri-dockerd/v${VER}/packaging/systemd/cri-docker.service
curl -fsSL -o /etc/systemd/system/cri-docker.socket \
  https://raw.githubusercontent.com/Mirantis/cri-dockerd/v${VER}/packaging/systemd/cri-docker.socket
sed -i 's|/usr/bin/cri-dockerd|/usr/local/bin/cri-dockerd|' /etc/systemd/system/cri-docker.service

systemctl daemon-reload
systemctl enable --now cri-docker.socket cri-docker.service
systemctl status cri-docker --no-pager
ls -l /run/cri-dockerd.sock
crictl --runtime-endpoint unix:///run/cri-dockerd.sock version
exit
```{{copy}}

**Why this works**

- `drain` cordons the node (marks it unschedulable) and evicts its pods. `--ignore-daemonsets` is
  needed because DaemonSet pods would be recreated straight away anyway. `--delete-emptydir-data`
  accepts losing `emptyDir` scratch data. `--force` evicts bare pods that no controller manages.
- `docker.io` provides `dockerd`. cri-dockerd is only a translator, so it is useless until a Docker
  daemon is running behind it.
- `install -m 0755` copies the binary and makes it executable in one step.
- The upstream unit file expects the binary at `/usr/bin/cri-dockerd`. The `sed` rewrites
  `ExecStart` to where you actually put it. Without that, the service fails with
  `No such file or directory`.
- `cri-docker.socket` creates `/run/cri-dockerd.sock` and starts the service on demand.
  `enable --now` starts both units now and on every boot.
- `crictl --runtime-endpoint ...` talks CRI to the socket, exactly as the kubelet will. If it
  answers, the kubelet can too.

**Common mistakes**

- Running the install on the controlplane instead of node01. The checker only looks at node01.
- Forgetting the `sed` on the unit file. `systemctl status cri-docker` then shows `status=203/EXEC`.
- Forgetting `systemctl daemon-reload` after writing the unit files. systemd reports
  `Unit cri-docker.service not found`.
- Starting the service but not the socket (or the reverse). The checker wants both active.

**Check it yourself**

```plain
ssh node01 'systemctl is-active docker cri-docker.socket cri-docker.service; ls -l /run/cri-dockerd.sock'
ssh node01 'crictl --runtime-endpoint unix:///run/cri-dockerd.sock version'
k get node node01
```{{exec}}

`node01` should show `Ready,SchedulingDisabled`: still running on containerd, and drained.

</details>
