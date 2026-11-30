## Task

On `node01`:

1. Load `overlay` and `br_netfilter` **now**, and make them load on boot via
   `/etc/modules-load.d/k8s.conf`
2. Set these persistently in `/etc/sysctl.d/k8s.conf`, then apply without rebooting:
   - `net.bridge.bridge-nf-call-iptables = 1`
   - `net.bridge.bridge-nf-call-ip6tables = 1`
   - `net.ipv4.ip_forward = 1`
3. Verify all three read back as `1`

<details><summary>Hint</summary>

`sysctl --system` reloads everything under `/etc/sysctl.d/`. Loading `br_netfilter` **before**
setting the bridge sysctls matters — the keys do not exist until the module is in.

</details>

<details><summary>Solution</summary>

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
sysctl --system'
```{{exec}}

</details>
