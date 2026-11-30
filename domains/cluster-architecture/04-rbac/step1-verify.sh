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
AS="--as=system:serviceaccount:exercise-04:dev-sa"
kubectl get ns exercise-04 >/dev/null 2>&1 || need "namespace exercise-04 missing"
assert_cmd "ServiceAccount dev-sa exists" kubectl -n exercise-04 get sa dev-sa
assert_cmd "Role pod-manager exists"      kubectl -n exercise-04 get role pod-manager
assert_cmd "RoleBinding dev-pod-access exists" kubectl -n exercise-04 get rolebinding dev-pod-access
for v in get list watch create delete; do
  assert_eq "$(kubectl auth can-i $v pods -n exercise-04 $AS 2>/dev/null)" "yes" "can $v pods"
done
assert_eq "$(kubectl auth can-i list services  -n exercise-04 $AS 2>/dev/null)" "yes" "can list services"
assert_eq "$(kubectl auth can-i delete services -n exercise-04 $AS 2>/dev/null)" "no" "cannot delete services (over-grant check)"
assert_eq "$(kubectl auth can-i list pods -n default $AS 2>/dev/null)" "no" "cannot list pods in default (scope check)"
done_or_die
