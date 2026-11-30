## Done

**Takeaways**

- The pod CIDR has one source of truth: `--cluster-cidr` on the controller manager. Node
  `.spec.podCIDR` values are slices of it, and the CNI's IP pool must match it.
- A CIDR mismatch never looks like a CNI error. Pods start, get IPs, and then time out talking to
  each other, which sends people off debugging NetworkPolicies for 20 minutes.
- Operator-managed CNIs follow two steps: install the operator and its CRDs, then declare the result
  you want in a custom resource (`Installation default`).
- Large manifests need `kubectl apply --server-side`.
- `/etc/cni/net.d/` holds the CNI config the kubelet reads (the alphabetically first file wins). A
  node `NotReady` with `cni plugin not initialized` means that directory is empty or the CNI
  DaemonSet is not running.

**Fastest exam-time commands**

```plain
grep cluster-cidr /etc/kubernetes/manifests/kube-controller-manager.yaml
k get nodes -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.podCIDR}{"\n"}{end}'
ls /etc/cni/net.d/
k get ippools -o wide     # once Calico owns the network
```{{copy}}

**Docs**

- [Network Plugins](https://kubernetes.io/docs/concepts/extend-kubernetes/compute-storage-net/network-plugins/)
- [Cluster Networking](https://kubernetes.io/docs/concepts/cluster-administration/networking/)
- [kube-controller-manager reference](https://kubernetes.io/docs/reference/command-line-tools-reference/kube-controller-manager/)
- [Server-Side Apply](https://kubernetes.io/docs/reference/using-api/server-side-apply/)
- [Custom Resources](https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/)
