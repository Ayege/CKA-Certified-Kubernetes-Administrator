## Task

You have been asked to put Calico on this cluster using the Tigera operator. Before installing
anything, find out which pod CIDR the cluster was built with, because the CNI config must match it.

1. Find the cluster's pod CIDR from two sources that must agree:
   - `--cluster-cidr` in `/etc/kubernetes/manifests/kube-controller-manager.yaml` (on the controlplane)
   - `.spec.podCIDR` on each node (each node gets a slice of the cluster CIDR)
2. Install the Tigera operator from
   `https://raw.githubusercontent.com/projectcalico/calico/v3.28.2/manifests/tigera-operator.yaml`.
   It creates the namespace `tigera-operator`.
3. Wait until the `tigera-operator` deployment in `tigera-operator` is available.

<details><summary>What the checker verifies</summary>

- `--cluster-cidr` can be read from the controller-manager manifest.
- The `tigera-operator` namespace exists.
- At least 5 Calico/Tigera CRDs (`projectcalico` or `tigera` in the name) are installed.
- The `installations.operator.tigera.io` CRD exists.
- The `tigera-operator` deployment has at least 1 available replica (it waits up to about 2 minutes).

</details>

<details><summary>Hint</summary>

- `grep` the controller-manager manifest for `cluster-cidr`. For the nodes, use a jsonpath `range`
  over `.items[*]` that prints `.spec.podCIDR`.
- The operator manifest is too large for client-side apply (the `last-applied-configuration`
  annotation goes over 256 KiB). Use `k apply --server-side -f ...`.
- Docs: [Network Plugins](https://kubernetes.io/docs/concepts/extend-kubernetes/compute-storage-net/network-plugins/),
  [kube-controller-manager flags](https://kubernetes.io/docs/reference/command-line-tools-reference/kube-controller-manager/),
  [Server-Side Apply](https://kubernetes.io/docs/reference/using-api/server-side-apply/).

</details>

<details><summary>Solution</summary>

On the **controlplane**:

```plain
grep cluster-cidr /etc/kubernetes/manifests/kube-controller-manager.yaml
k get nodes -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.podCIDR}{"\n"}{end}'
k apply --server-side -f https://raw.githubusercontent.com/projectcalico/calico/v3.28.2/manifests/tigera-operator.yaml
k -n tigera-operator rollout status deploy/tigera-operator --timeout=180s
k get crd | grep -c 'projectcalico\|tigera'
```{{exec}}

**Why this works**

- The controller manager is a static pod, so its flags are in its manifest on disk. `--cluster-cidr`
  (for example `192.168.0.0/16`) is the whole pod range. Each node's `.spec.podCIDR` (for example
  `192.168.1.0/24`) must fall inside it.
- The operator pattern: you install one controller (the Tigera operator) plus its CRDs. Later you
  describe the result you want in a custom resource (`Installation`), and the operator deploys and
  manages Calico for you.
- `--server-side` makes the API server track field ownership instead of storing the whole object in
  an annotation, so very large CRDs apply cleanly.
- `rollout status` blocks until the deployment's pods are available, so you know the operator is
  actually running, not just created.

**Common mistakes**

- Plain `k apply -f` on the operator manifest fails with
  `metadata.annotations: Too long: must have at most 262144 bytes`.
- Guessing the common `10.244.0.0/16` instead of reading the manifest. The value on this cluster is
  the only one that counts.
- Mixing up the service CIDR (`--service-cluster-ip-range`) with the pod CIDR (`--cluster-cidr`).

**Check it yourself**

```plain
k -n tigera-operator get deploy tigera-operator
k get crd installations.operator.tigera.io
```{{exec}}

</details>
