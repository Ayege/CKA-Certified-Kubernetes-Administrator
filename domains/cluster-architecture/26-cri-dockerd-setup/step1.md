## Task

1. Drain `node01` from the control plane
2. On `node01`: install Docker, then install `cri-dockerd`
3. Enable and start `cri-docker.socket` and `cri-docker.service`
4. Confirm the socket exists at `/run/cri-dockerd.sock`

Do **not** touch the kubelet yet — that is the next step.

<details><summary>Hint</summary>

The `.deb` releases are on GitHub under `Mirantis/cri-dockerd`. Pick the `amd64` package matching
this Ubuntu release, or use the generic tarball and write the units yourself.

Docker first: `cri-dockerd` will start but do nothing useful without a Docker daemon behind it.

</details>

<details><summary>Solution</summary>

```plain
k drain node01 --ignore-daemonsets --delete-emptydir-data --force
ssh node01
```{{exec}}

On node01:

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
```{{copy}}

</details>
