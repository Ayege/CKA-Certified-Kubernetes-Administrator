### Q8 — 8 points · Cluster Architecture

**On `node01`** (`ssh node01`), set up `cri-dockerd`. The Docker engine is already running there.

1. Install the Debian package `~/cri-dockerd.deb` with `dpkg`
2. Enable and start the `cri-docker` service
3. Set these kernel parameters, and make them persist across reboots:
   - `net.bridge.bridge-nf-call-iptables` = `1`
   - `net.ipv6.conf.all.forwarding` = `1`
   - `net.ipv4.ip_forward` = `1`
   - `net.netfilter.nf_conntrack_max` = `131072`

Do not point the kubelet at cri-dockerd.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
