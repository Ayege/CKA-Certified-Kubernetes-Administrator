## Task

The operator is running but does nothing until you tell it what to build. Create the cluster-scoped
`Installation` resource that configures Calico's networking.

Create an `Installation` (`apiVersion: operator.tigera.io/v1`) named `default` that has:

1. a `calicoNetwork` section with **exactly one** IP pool
2. a pool `cidr` that **exactly matches** the cluster's `--cluster-cidr` from step 1
3. `encapsulation: VXLANCrossSubnet`
4. `natOutgoing: Enabled`
5. `nodeSelector: all()`

<details><summary>What the checker verifies</summary>

- `Installation` `default` exists.
- `spec.calicoNetwork.ipPools[0].cidr` equals the `--cluster-cidr` in the controller-manager
  manifest, character for character.
- The pool's `encapsulation` is `VXLANCrossSubnet`.
- The pool's `natOutgoing` is `Enabled`.
- The pool's `nodeSelector` is `all()`.
- There is exactly one IP pool.
- At least one node is still Ready. If the `calico-system` namespace appears, it notes that the
  operator reconciled. Because another CNI already owns the network here, that part is info only.

</details>

<details><summary>Hint</summary>

- The IP pools go under `spec.calicoNetwork.ipPools` as a list. `Installation` is cluster-scoped,
  so it has no namespace.
- Do not retype the CIDR. Capture it with `grep -oP '(?<=--cluster-cidr=)\S+' <manifest>` into a
  shell variable, and use an **unquoted** heredoc so the variable expands.
- `k explain installation.spec.calicoNetwork.ipPools` works once the CRD is installed.
- Docs: [Cluster Networking](https://kubernetes.io/docs/concepts/cluster-administration/networking/),
  [Custom Resources](https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/).

</details>

<details><summary>Solution</summary>

On the **controlplane**:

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
k get installation default -o jsonpath='{.spec.calicoNetwork.ipPools}{"\n"}'
```{{exec}}

**Why this works**

- The operator only acts on an `Installation` named `default`. Any other name is ignored.
- `cidr` must equal `--cluster-cidr`. Otherwise Calico would hand out IPs that the controller
  manager's per-node ranges and the routing do not expect.
- `<<EOF` (unquoted) lets the shell substitute `$CIDR`. A quoted `<<'EOF'` would send the literal
  text `$CIDR`.
- `VXLANCrossSubnet` encapsulates traffic only when it crosses a subnet boundary, and routes it
  natively within a subnet. It is the usual default for clouds and labs.
- `natOutgoing: Enabled` masquerades pod traffic leaving the cluster, so pods can reach the
  internet. `nodeSelector: all()` makes the pool usable on every node. `blockSize: 26` is the
  per-node allocation block (64 IPs). It is not graded, but it is the normal default.

**Common mistakes**

- Typing the CIDR by hand and getting one octet or the mask wrong. The checker compares it exactly.
- Using `<<'EOF'`, which leaves the literal `$CIDR` in the object. The API server rejects it, or the
  check fails.
- Putting `ipPools` directly under `spec` instead of under `spec.calicoNetwork`.
- Adding a second pool "just in case". The checker requires exactly one.

**Check it yourself**

```plain
grep cluster-cidr /etc/kubernetes/manifests/kube-controller-manager.yaml
k get installation default -o yaml | grep -A6 ipPools
k get ns calico-system
```{{exec}}

`calico-system` may not appear, because another CNI owns the network here. That is expected.

</details>
