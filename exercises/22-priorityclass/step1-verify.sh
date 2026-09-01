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
H=$(kubectl get priorityclass high-priority -o json 2>/dev/null)
[ -z "$H" ] && need "PriorityClass high-priority not found"
assert_eq "$(echo "$H" | jq -r '.value')" "1000" "high-priority value 1000"
assert_eq "$(echo "$H" | jq -r '.preemptionPolicy')" "PreemptLowerPriority" "high-priority preempts"
L=$(kubectl get priorityclass low-priority -o json 2>/dev/null)
[ -z "$L" ] && need "PriorityClass low-priority not found"
assert_eq "$(echo "$L" | jq -r '.value')" "10" "low-priority value 10"
assert_eq "$(echo "$L" | jq -r '.preemptionPolicy')" "Never" "low-priority never preempts"
waitfor 30 sh -c 'kubectl get pod critical-app -o jsonpath="{.status.phase}" | grep -qx Running'
C=$(kubectl get pod critical-app -o json 2>/dev/null)
[ -z "$C" ] && need "pod critical-app not found"
assert_eq "$(echo "$C" | jq -r '.spec.priorityClassName')" "high-priority" "critical-app uses high-priority"
assert_eq "$(echo "$C" | jq -r '.spec.priority')" "1000" "critical-app resolved to priority 1000"
assert_eq "$(echo "$C" | jq -r '.status.phase')" "Running" "critical-app is Running"
B=$(kubectl get pod background-job -o json 2>/dev/null)
[ -z "$B" ] && need "pod background-job not found"
assert_eq "$(echo "$B" | jq -r '.spec.priorityClassName')" "low-priority" "background-job uses low-priority"
assert_eq "$(echo "$B" | jq -r '.spec.priority')" "10" "background-job resolved to priority 10"
done_or_die
