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
C=$(kubectl -n exercise-23 get cm capacity-report -o json 2>/dev/null)
[ -z "$C" ] && need "ConfigMap exercise-23/capacity-report not found"
ALLOC=$(echo "$C" | jq -r '.data["node-allocatable-cpu"] // ""' | tr -dc '0-9')
PER=$(echo   "$C" | jq -r '.data["per-pod-cpu"] // ""'          | tr -dc '0-9')
[ -z "$ALLOC" ] && need "key 'node-allocatable-cpu' missing or not numeric"
[ -z "$PER" ]   && need "key 'per-pod-cpu' missing or not numeric"
echo "  you reported: allocatable=${ALLOC}m  per-pod=${PER}m"

REAL=$(kubectl get nodes -o json | jq -r '
  [.items[] | select((.spec.unschedulable // false) | not) | .status.allocatable.cpu
   | if test("m$") then (rtrimstr("m") | tonumber) else (tonumber * 1000) end] | add')
echo "  actual total allocatable: ${REAL}m"
LO=$(( REAL * 80 / 100 )); HI=$(( REAL * 125 / 100 ))
if [ "$ALLOC" -ge "$LO" ] && [ "$ALLOC" -le "$HI" ]; then
  ok "node-allocatable-cpu is within 20% of the real figure"
else
  bad "node-allocatable-cpu=${ALLOC}m is not close to the actual ${REAL}m"
fi
assert_ge "$PER" 50 "per-pod-cpu is at least 50m (a real request, not zero)"
FREE=$(( REAL * 70 / 100 ))
if [ $(( PER * 3 )) -le "$FREE" ]; then
  ok "3 x ${PER}m fits inside the schedulable headroom"
else
  bad "3 x ${PER}m = $(( PER * 3 ))m will not fit — the control plane already reserves a share"
fi
done_or_die
