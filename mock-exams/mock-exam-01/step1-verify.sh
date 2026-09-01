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
AS="--as=system:serviceaccount:ops:ci-reader"
assert_cmd "ServiceAccount ops/ci-reader exists" kubectl -n ops get sa ci-reader
assert_cmd "ClusterRole log-reader exists" kubectl get clusterrole log-reader
if kubectl -n ops get rolebinding ci-log-access >/dev/null 2>&1; then
  ok "RoleBinding ops/ci-log-access exists (correct: namespace-scoped grant of a ClusterRole)"
  assert_eq "$(kubectl -n ops get rolebinding ci-log-access -o jsonpath='{.roleRef.kind}')" "ClusterRole" "binding references a ClusterRole"
elif kubectl get clusterrolebinding ci-log-access >/dev/null 2>&1; then
  bad "you created a ClusterRoleBinding — that grants access in every namespace, not only ops"
else
  bad "no binding named ci-log-access found"
fi
assert_eq "$(kubectl auth can-i get pods/log -n ops $AS 2>/dev/null)" "yes" "can read pod logs in ops"
assert_eq "$(kubectl auth can-i list pods   -n ops $AS 2>/dev/null)" "yes" "can list pods in ops"
assert_eq "$(kubectl auth can-i get pods/log -n data $AS 2>/dev/null)" "no" "cannot read logs in data"
assert_eq "$(kubectl auth can-i create pods/exec -n ops $AS 2>/dev/null)" "no" "cannot exec into pods"
assert_eq "$(kubectl auth can-i delete pods -n ops $AS 2>/dev/null)" "no" "cannot delete pods"
done_or_die
