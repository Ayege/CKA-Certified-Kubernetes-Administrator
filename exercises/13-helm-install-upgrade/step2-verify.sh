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
V=$(helm get values web -n exercise-13 -o json 2>/dev/null | jq -r '.replicaCount')
assert_eq "$V" "2" "values are back to replicaCount=2"
assert_ge "$(helm history web -n exercise-13 -o json 2>/dev/null | jq -r 'length')" 3 "rollback recorded as a new revision"
LAST=$(helm history web -n exercise-13 -o json 2>/dev/null | jq -r '.[-1].description')
assert_contains "$LAST" "Rollback" "latest history entry is a rollback"
assert_eq "$(helm list -n exercise-13 -o json 2>/dev/null | jq -r '.[] | select(.name=="web") | .status')" "deployed" "release is deployed"
waitfor 45 sh -c 'kubectl -n exercise-13 get deploy -o json | jq -e "[.items[].status.availableReplicas] | add == 2" >/dev/null'
assert_eq "$(kubectl -n exercise-13 get deploy -o json 2>/dev/null | jq -r '[.items[].status.availableReplicas // 0] | add')" "2" "2 pods available again"
done_or_die
