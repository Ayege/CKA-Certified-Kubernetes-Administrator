## 27 — CNI: Tigera Operator & Calico

**Read this before you start.** This cluster already has a working CNI. You are installing the
Tigera operator alongside it and configuring a Calico `Installation` resource, which is the part
the exam actually tests: finding the cluster's pod CIDR and making the CNI config agree with it.
Calico will not take over the running network here, and that is fine — the graded outcome is the
operator plus a correctly configured `Installation`.

The failure mode this teaches is real and brutal: if the CNI's pod CIDR does not match
`--cluster-cidr` on the controller manager, pods get addresses the cluster cannot route, everything
appears to start, and nothing can talk to anything.
