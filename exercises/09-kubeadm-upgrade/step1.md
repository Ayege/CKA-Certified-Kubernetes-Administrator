## Task

Upgrade the control plane to the next patch release available in the apt repo. Run everything on
**controlplane**.

1. Find the current version (`kubeadm version -o short`) and the next higher patch in
   `apt-cache madison kubeadm`. For example, `1.34.1-1.1` → `1.34.2-1.1`.
2. Upgrade the `kubeadm` package, review `kubeadm upgrade plan`, then run `kubeadm upgrade apply`.
3. Upgrade the `kubelet` and `kubectl` packages to the same version, then restart the kubelet.
4. `controlplane` must end up `Ready` and report the new version in `k get nodes`.

<details><summary>What the checker verifies</summary>

- The `controlplane` kubelet version differs from the recorded starting version
- `kubeadm version -o short` differs from the starting version
- `controlplane` is `Ready` (it waits about a minute)
- The API server answers `/readyz`
- The `kube-apiserver` static pod is listed in `kube-system`

</details>

<details><summary>Hint</summary>

The packages are **held** (`apt-mark showhold`), so `apt-get install` keeps the old version until
you unhold them. Install with an exact version, `apt-get install -y kubeadm=<version>`, and pass
the matching `vX.Y.Z` to `kubeadm upgrade apply`. Copy it from the `upgrade plan` output.

Docs: [Upgrading kubeadm clusters](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/).
If the repo has no newer patch, see [Changing the Kubernetes package repository](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/change-package-repository/).

</details>

<details><summary>Solution</summary>

```plain
apt-mark unhold kubeadm kubelet kubectl
apt-get update -qq
CUR=$(dpkg-query -W -f='${Version}' kubeadm)
TARGET=$(apt-cache madison kubeadm | awk '{print $3}' | sort -V | awk -v c="$CUR" 'f{print; exit} $0==c{f=1}')
echo "current: $CUR   target: $TARGET"
apt-get install -y kubeadm="$TARGET"
kubeadm version -o short
kubeadm upgrade plan
kubeadm upgrade apply -y "$(kubeadm version -o short)"
k drain controlplane --ignore-daemonsets --delete-emptydir-data
apt-get install -y kubelet="$TARGET" kubectl="$TARGET"
apt-mark hold kubeadm kubelet kubectl
systemctl daemon-reload && systemctl restart kubelet
k uncordon controlplane
k get nodes
```{{exec}}

If `target` prints empty, there is no newer patch in this minor's repo. Check
`/etc/apt/sources.list.d/` and the docs link in the hint.

**Why this works**

- `apt-mark unhold` releases the pin that stops these packages from being upgraded by accident.
  Without it, apt quietly keeps the old version.
- `TARGET` is the version listed right after the installed one in sorted `madison` output, which is
  the next patch. The exam usually names the target. Here you have to discover it.
- `kubeadm upgrade apply vX.Y.Z` upgrades the control-plane **static pods** (apiserver,
  controller-manager, scheduler, etcd) and renews certificates. It does **not** touch the kubelet
  binary.
- The kubelet is a systemd service installed by a package, so it's upgraded with apt.
  `daemon-reload` picks up any changed unit files and `restart` runs the new binary. Only then does
  `k get nodes` show the new version.
- Draining around the kubelet restart is the documented procedure. It moves workloads off while the
  node's agent restarts.

**Common mistakes**

- Skipping `unhold`. The install "succeeds" at the old version and every later step makes no sense.
- Running `kubeadm upgrade apply` before upgrading the kubeadm package. It refuses to go higher than
  its own version.
- Upgrading only kubeadm. The static pods are new, but `k get nodes` still shows the old kubelet
  version and the first check fails.
- Forgetting `k uncordon controlplane`. The node stays `SchedulingDisabled`.

**Check it yourself**

```plain
k get nodes
kubeadm version -o short
k -n kube-system get pods -l tier=control-plane
```{{exec}}

</details>
