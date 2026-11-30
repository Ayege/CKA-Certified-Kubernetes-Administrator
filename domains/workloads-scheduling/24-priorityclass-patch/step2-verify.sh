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
waitfor 40 sh -c 'kubectl -n exercise-24 get deploy background-app -o jsonpath="{.status.availableReplicas}" | grep -qx 1'
B=$(kubectl -n exercise-24 get pods -o json 2>/dev/null | jq -c '[.items[] | select(.metadata.name | startswith("background-app-")) | select(.status.phase=="Running")][0]')
[ "$B" = "null" ] || [ -z "$B" ] && need "no Running background-app pod"
C=$(kubectl -n exercise-24 get pods -o json 2>/dev/null | jq -c '[.items[] | select(.metadata.name | startswith("critical-app-")) | select(.status.phase=="Running")][0]')
[ "$C" = "null" ] || [ -z "$C" ] && need "no Running critical-app pod"
BP=$(echo "$B" | jq -r '.spec.priority')
CP=$(echo "$C" | jq -r '.spec.priority')
echo "  critical-app=$CP   background-app=$BP"
assert_eq "$(echo "$B" | jq -r '.spec.priorityClassName // "none"')" "none" "background-app has no priority class"
assert_eq "$BP" "0" "background-app resolved to priority 0"
[ "$CP" -gt "$BP" ] && ok "critical-app outranks background-app" || bad "critical-app does not outrank background-app"
assert_eq "$(echo "$B" | jq -r '.status.phase')" "Running" "background-app is Running"
done_or_die
