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
[ -f /opt/.broke ] && ok "the sabotage was run" || need "you have not run /opt/break.sh yet — this question has not started"
[ -f /etc/kubernetes/manifests/kube-apiserver.yaml ] || need "kube-apiserver.yaml is missing entirely"
echo "  waiting for the API server..."
waitfor 45 kubectl get --raw=/readyz
assert_cmd "API server answers /readyz" kubectl get --raw=/readyz
assert_cmd "kubectl get nodes works" kubectl get nodes
assert_cmd "kubectl get pods -A works" kubectl get pods -A
TOTAL=$(kubectl get nodes --no-headers 2>/dev/null | wc -l)
assert_eq "$(kubectl get nodes --no-headers 2>/dev/null | grep -cw Ready)" "${TOTAL:-0}" "all $TOTAL nodes Ready"
assert_cmd "Q1 objects intact" kubectl get clusterrole log-reader
assert_cmd "Q3 objects intact" kubectl -n data get netpol cache-lockdown
assert_cmd "Q4 objects intact" kubectl -n data get pvc exam-pvc
done_or_die
