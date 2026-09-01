#!/bin/bash
export KUBECONFIG=${KUBECONFIG:-/root/.kube/config}
if ! command -v jq >/dev/null 2>&1; then
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq jq >/dev/null 2>&1
fi
command -v jq >/dev/null 2>&1 || { echo "  [FAIL] jq missing. Run: apt-get install -y jq"; exit 1; }
FAILED=0
ok()   { echo "  [PASS] $1"; }
bad()  { echo "  [FAIL] $1"; FAILED=1; }
need() { echo "  [FAIL] $1"; exit 1; }
assert_eq()       { if [ "$1" = "$2" ]; then ok "$3"; else bad "$3 (got '$1', want '$2')"; fi; }
assert_ne()       { if [ "$1" != "$2" ]; then ok "$3"; else bad "$3 (value is '$1')"; fi; }
assert_contains() { case "$1" in *"$2"*) ok "$3" ;; *) bad "$3 (missing '$2')" ;; esac; }
assert_cmd()      { local l="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$l"; else bad "$l"; fi; }
assert_ge()       { if [ "${1:-0}" -ge "$2" ] 2>/dev/null; then ok "$3"; else bad "$3 (got '${1:-0}', want >= $2)"; fi; }
waitfor() { # waitfor <seconds> <cmd...>
  local n=$1; shift
  for _ in $(seq 1 "$n"); do "$@" >/dev/null 2>&1 && return 0; sleep 2; done
  return 1
}
done_or_die() {
  if [ "$FAILED" -eq 0 ]; then echo; echo "All checks passed."; exit 0
  else echo; echo "Some checks failed. Fix them and press Check again."; exit 1; fi
}
I=$(kubectl get installation default -o json 2>/dev/null)
[ -z "$I" ] && need "Installation 'default' not found. Create it with apiVersion operator.tigera.io/v1."
ok "Installation 'default' exists"
REAL=$(grep -oP '(?<=--cluster-cidr=)\S+' /etc/kubernetes/manifests/kube-controller-manager.yaml 2>/dev/null)
POOL=$(echo "$I" | jq -r '.spec.calicoNetwork.ipPools[0].cidr // "none"')
echo "  cluster CIDR: $REAL    Installation pool: $POOL"
assert_eq "$POOL" "$REAL" "ipPool CIDR matches the cluster pod CIDR exactly"
assert_eq "$(echo "$I" | jq -r '.spec.calicoNetwork.ipPools[0].encapsulation // "none"')" "VXLANCrossSubnet" "encapsulation VXLANCrossSubnet"
assert_eq "$(echo "$I" | jq -r '.spec.calicoNetwork.ipPools[0].natOutgoing // "none"')" "Enabled" "natOutgoing Enabled"
assert_eq "$(echo "$I" | jq -r '.spec.calicoNetwork.ipPools[0].nodeSelector // "none"')" "all()" "nodeSelector all()"
assert_eq "$(echo "$I" | jq -r '[.spec.calicoNetwork.ipPools[]] | length')" "1" "exactly one IP pool"
if kubectl get ns calico-system >/dev/null 2>&1; then
  ok "operator reconciled and created the calico-system namespace"
else
  echo "  [info] calico-system not created — expected when another CNI already owns the network"
fi
assert_ge "$(kubectl get nodes --no-headers 2>/dev/null | grep -cw Ready)" 1 "cluster still healthy"
done_or_die
