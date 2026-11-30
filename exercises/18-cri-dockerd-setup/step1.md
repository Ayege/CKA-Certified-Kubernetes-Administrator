## Task

You are preparing `node01` for a container runtime, as the first step of a kubeadm install. All of
this happens **on `node01`**, not on controlplane.

1. Load the kernel modules `overlay` and `br_netfilter` **now** (without a reboot)
2. Make them load on every boot by listing both in `/etc/modules-load.d/k8s.conf`
3. Write these three sysctls to `/etc/sysctl.d/k8s.conf` so they persist:
   - `net.bridge.bridge-nf-call-iptables = 1`
   - `net.bridge.bridge-nf-call-ip6tables = 1`
   - `net.ipv4.ip_forward = 1`
4. Apply them without rebooting, and confirm all three read back as `1`

<details><summary>What the checker verifies</summary>

All checks run on `node01` over SSH:

- `overlay` is loaded (`lsmod`)
- `br_netfilter` is loaded
- `/etc/modules-load.d/k8s.conf` exists and lists both `overlay` and `br_netfilter`
- `sysctl -n` returns `1` for each of the three keys
- `/etc/sysctl.d/k8s.conf` exists (so the settings survive a reboot)

</details>

<details><summary>Hint</summary>

`modprobe <module>` loads a module now, and a file in `/etc/modules-load.d/` loads it at boot.
`sysctl --system` re-reads every file under `/etc/sysctl.d/`. Order matters: load `br_netfilter`
**before** applying the bridge sysctls, because those keys don't exist until the module is in.
Docs: [Container Runtimes → Install and configure prerequisites](https://kubernetes.io/docs/setup/production-environment/container-runtimes/#install-and-configure-prerequisites).

</details>

<details><summary>Solution</summary>

Run from **controlplane**. Each command is sent to node01 over SSH:

```plain
ssh node01 'cat > /etc/modules-load.d/k8s.conf <<EOF
overlay
br_netfilter
EOF
modprobe overlay
modprobe br_netfilter
cat > /etc/sysctl.d/k8s.conf <<EOF
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF
sysctl --system >/dev/null
sysctl net.bridge.bridge-nf-call-iptables net.bridge.bridge-nf-call-ip6tables net.ipv4.ip_forward'
```{{exec}}

**Why this works**

- `/etc/modules-load.d/*.conf` is read by `systemd-modules-load` at boot, one module name per line.
  `modprobe` loads the modules immediately, so you don't have to reboot.
- `/etc/sysctl.d/*.conf` is the persistent location. `sysctl --system` applies every file there right
  now, the same way boot does.
- `br_netfilter` is loaded before `sysctl --system` runs, so the `net.bridge.*` keys exist when they
  are written.
- The last line prints all three values so you can see `= 1` for each.

**Common mistakes**

- Running the commands on controlplane instead of node01: the checker reads node01 and fails.
- Setting the sysctls before loading `br_netfilter`:
  `sysctl: cannot stat /proc/sys/net/bridge/bridge-nf-call-iptables: No such file or directory`.
- Only running `modprobe`/`sysctl -w`: it works until the next reboot, and the checker flags the
  missing persistence files.
- Writing to `/etc/sysctl.conf` instead of `/etc/sysctl.d/k8s.conf`: it would persist, but this
  task (and most guides) name the drop-in file explicitly.

**Check it yourself**

```plain
ssh node01 'lsmod | grep -E "^(overlay|br_netfilter)"'
ssh node01 'cat /etc/modules-load.d/k8s.conf /etc/sysctl.d/k8s.conf'
ssh node01 'sysctl net.bridge.bridge-nf-call-iptables net.bridge.bridge-nf-call-ip6tables net.ipv4.ip_forward'
```{{exec}}

</details>
