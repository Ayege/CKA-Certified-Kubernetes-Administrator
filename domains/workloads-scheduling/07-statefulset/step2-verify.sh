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
if kubectl -n exercise-07 get sts mysql >/dev/null 2>&1; then
  bad "StatefulSet mysql still exists — delete it to complete this step"
else
  ok "StatefulSet deleted"
fi
N=$(kubectl -n exercise-07 get pvc -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.name | startswith("data-mysql-"))] | length')
assert_ge "$N" 3 "PVCs survived the StatefulSet deletion (found $N)"
B=$(kubectl -n exercise-07 get pvc -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.name | startswith("data-mysql-")) | select(.status.phase=="Bound")] | length')
assert_ge "$B" 3 "surviving PVCs are still Bound"
for i in 0 1 2; do
  assert_cmd "PVC data-mysql-$i retained" kubectl -n exercise-07 get pvc data-mysql-$i
done
if kubectl -n exercise-07 get pvc data-mysql-4 >/dev/null 2>&1; then
  echo "  [info] data-mysql-3/4 from the scale-up are also retained — scaling down never reclaims storage"
fi
done_or_die
