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
H=$(kubectl -n exercise-16 get hpa -o json 2>/dev/null | jq -c '[.items[] | select(.spec.scaleTargetRef.name=="load-app")][0]')
[ "$H" = "null" ] || [ -z "$H" ] && need "no HPA targeting load-app"
CUR=$(echo "$H" | jq -r '.status.currentMetrics[0].resource.current.averageUtilization // "unknown"')
DES=$(echo "$H" | jq -r '.status.desiredReplicas // 0')
REP=$(kubectl -n exercise-16 get deploy load-app -o jsonpath='{.status.replicas}' 2>/dev/null)
echo "  current CPU utilization: ${CUR}%   desired: ${DES}   actual replicas: ${REP:-0}"
[ "$CUR" = "unknown" ] && bad "HPA still reports unknown CPU — metrics-server or the CPU request is the problem" \
                       || ok "HPA is reading real CPU metrics (${CUR}%)"
assert_ge "${DES:-0}" 2 "HPA wants more than 1 replica"
assert_ge "${REP:-0}" 2 "deployment has actually scaled up"
assert_ge "$(kubectl -n exercise-16 get pods --no-headers 2>/dev/null | grep -c load-app)" 2 "multiple load-app pods running"
done_or_die
