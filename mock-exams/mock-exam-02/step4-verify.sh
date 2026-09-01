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
assert_eq "$(kubectl get node node01 -o jsonpath='{.spec.unschedulable}' 2>/dev/null)" "" "node01 was returned to service (uncordoned)"
D=$(kubectl get deploy resilient -o json 2>/dev/null)
[ -z "$D" ] && need "deployment resilient not found in default"
assert_eq "$(echo "$D" | jq -r '.spec.replicas')" "5" "scaled to 5 replicas"
waitfor 40 sh -c 'kubectl get deploy resilient -o jsonpath="{.status.availableReplicas}" | grep -qx 5'
assert_eq "$(kubectl get deploy resilient -o jsonpath='{.status.availableReplicas}' 2>/dev/null)" "5" "5 replicas available"
assert_ge "$(kubectl get pods -o json --field-selector spec.nodeName=node01 2>/dev/null | jq -r '[.items[] | select(.metadata.name|startswith("resilient-"))] | length')" 1 "node01 is taking pods again"
if [ -f /opt/.drained ]; then ok "a cordon/drain was recorded during this exam"
else echo "  [info] no cordon was observed by the watcher — grading the end state only"; fi
assert_eq "$(kubectl get nodes --no-headers 2>/dev/null | grep -cw Ready)" "2" "both nodes Ready"
done_or_die
