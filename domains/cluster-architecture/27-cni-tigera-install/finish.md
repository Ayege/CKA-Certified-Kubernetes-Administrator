## Done

The number to always check first when pods have addresses but no connectivity:

```plain
grep cluster-cidr /etc/kubernetes/manifests/kube-controller-manager.yaml
k get nodes -o jsonpath='{range .items[*]}{.spec.podCIDR}{"\n"}{end}'
k get ippools -o wide     # once Calico owns the network
```{{copy}}

All three must agree. When they do not, the symptom is never "CNI misconfigured" — it is pods that
start fine and time out talking to each other, which sends people hunting NetworkPolicies for
twenty minutes.

Other CNI facts worth having: `/etc/cni/net.d/` holds the config the kubelet reads (lowest filename
wins), and a node stuck `NotReady` with `cni plugin not initialized` means that directory is empty
or the CNI DaemonSet is not running.
