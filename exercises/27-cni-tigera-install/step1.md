## Task

1. Find the cluster's pod CIDR. Two sources that must agree:
   - `--cluster-cidr` in `/etc/kubernetes/manifests/kube-controller-manager.yaml`
   - `.spec.podCIDR` on the nodes
2. Install the Tigera operator manifest
3. Wait for the `tigera-operator` deployment to become available

<details><summary>Hint</summary>

```plain
grep cluster-cidr /etc/kubernetes/manifests/kube-controller-manager.yaml
k get nodes -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.podCIDR}{"\n"}{end}'
```{{copy}}

The operator manifest lives at
`https://raw.githubusercontent.com/projectcalico/calico/v3.28.2/manifests/tigera-operator.yaml`.
Apply it with `--server-side` — it is large enough to blow the annotation size limit otherwise.

</details>

<details><summary>Solution</summary>

```plain
grep cluster-cidr /etc/kubernetes/manifests/kube-controller-manager.yaml
k apply --server-side -f https://raw.githubusercontent.com/projectcalico/calico/v3.28.2/manifests/tigera-operator.yaml
k -n tigera-operator rollout status deploy/tigera-operator --timeout=180s
k get crd | grep -c projectcalico
```{{exec}}

</details>
