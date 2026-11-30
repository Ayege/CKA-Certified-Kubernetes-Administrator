## Task

Create an `Installation` resource named `default` that:

- uses `calicoNetwork` with a single IP pool
- has a `cidr` **exactly matching** the cluster's pod CIDR from step 1
- uses `encapsulation: VXLANCrossSubnet`
- sets `natOutgoing: Enabled` and `nodeSelector: all()`

<details><summary>Hint</summary>

`apiVersion: operator.tigera.io/v1`, `kind: Installation`. The pool goes under
`spec.calicoNetwork.ipPools`.

Getting the CIDR wrong is the entire lesson here — copy it, do not retype it.

</details>

<details><summary>Solution</summary>

```plain
CIDR=$(grep -oP '(?<=--cluster-cidr=)\S+' /etc/kubernetes/manifests/kube-controller-manager.yaml)
echo "using $CIDR"
cat <<EOF | k apply -f -
apiVersion: operator.tigera.io/v1
kind: Installation
metadata:
  name: default
spec:
  calicoNetwork:
    ipPools:
    - blockSize: 26
      cidr: $CIDR
      encapsulation: VXLANCrossSubnet
      natOutgoing: Enabled
      nodeSelector: all()
EOF
k get installation default -o yaml
k get ns calico-system
```{{exec}}

</details>
