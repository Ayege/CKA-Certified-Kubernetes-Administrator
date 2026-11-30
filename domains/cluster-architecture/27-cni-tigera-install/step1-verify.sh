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
CIDR=$(grep -oP '(?<=--cluster-cidr=)\S+' /etc/kubernetes/manifests/kube-controller-manager.yaml 2>/dev/null)
echo "  cluster pod CIDR: ${CIDR:-<not found>}"
[ -n "$CIDR" ] && ok "cluster-cidr readable from the controller-manager manifest" || bad "could not read --cluster-cidr"
assert_cmd "tigera-operator namespace exists" kubectl get ns tigera-operator
N=$(kubectl get crd 2>/dev/null | grep -c 'projectcalico\|tigera')
assert_ge "$N" 5 "Calico/Tigera CRDs installed (found $N)"
assert_cmd "Installation CRD present" kubectl get crd installations.operator.tigera.io
waitfor 60 sh -c 'kubectl -n tigera-operator get deploy tigera-operator -o jsonpath="{.status.availableReplicas}" | grep -qE "^[1-9]"'
assert_ge "$(kubectl -n tigera-operator get deploy tigera-operator -o jsonpath='{.status.availableReplicas}' 2>/dev/null)" 1 "tigera-operator deployment is available"
done_or_die
