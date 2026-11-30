## 27 — CNI: Tigera Operator & Calico

Kubernetes does not network pods itself. A **CNI plugin** (Calico, Cilium, Flannel and others) gives
every pod an IP from the cluster's **pod CIDR** and makes those IPs routable between nodes. The
controller manager splits that CIDR (`--cluster-cidr`) into per-node ranges (`.spec.podCIDR`), and the
CNI's IP pool must agree with it. If they differ, pods get addresses the cluster cannot route:
everything shows `Running`, and nothing can talk to anything.

**Read this before you start.** This cluster already has a working CNI. You will install the Tigera
operator alongside it and configure a Calico `Installation` resource. That is the part the exam
tests: finding the pod CIDR and making the CNI config match it. Calico will not take over the running
network here, and that is fine. The graded outcome is the operator plus a correctly configured
`Installation`.

**What you will do**

1. Find the cluster's pod CIDR and install the Tigera operator.
2. Create an `Installation` whose IP pool matches that CIDR exactly.

The terminal waits until setup has finished (setup only prepares the shell; nothing CNI-related is
pre-installed). This scenario needs outbound internet to download the operator manifest.
