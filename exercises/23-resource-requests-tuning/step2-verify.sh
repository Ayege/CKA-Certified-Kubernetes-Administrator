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
D=$(kubectl -n exercise-23 get deploy sized-app -o json 2>/dev/null)
[ -z "$D" ] && need "deployment exercise-23/sized-app not found"
assert_eq "$(echo "$D" | jq -r '.spec.replicas')" "3" "still 3 replicas"
CPU=$(echo "$D" | jq -r '.spec.template.spec.containers[0].resources.requests.cpu // "none"')
MEM=$(echo "$D" | jq -r '.spec.template.spec.containers[0].resources.requests.memory // "none"')
echo "  current requests: cpu=$CPU memory=$MEM"
[ "$CPU" = "none" ] && bad "CPU request was removed entirely — the task requires at least 50m" || {
  M=$(awk -v c="$CPU" 'BEGIN{ if (c ~ /m$/) { sub(/m$/,"",c); printf "%d", c } else { printf "%d", c*1000 } }')
  assert_ge "$M" 50 "CPU request is at least 50m"
  ORIG=$(cat /opt/.orig-cpu 2>/dev/null || echo 99999)
  [ "$M" -lt "$ORIG" ] && ok "CPU request lowered from ${ORIG}m to ${M}m" || bad "CPU request is not lower than the original ${ORIG}m"; }
[ "$MEM" = "none" ] && bad "memory request removed — the task requires at least 32Mi" || ok "memory request set to $MEM"
waitfor 45 sh -c 'kubectl -n exercise-23 get deploy sized-app -o jsonpath="{.status.availableReplicas}" | grep -qx 3'
assert_eq "$(kubectl -n exercise-23 get deploy sized-app -o jsonpath='{.status.availableReplicas}' 2>/dev/null)" "3" "all 3 replicas available"
assert_eq "$(kubectl -n exercise-23 get pods --field-selector=status.phase=Pending --no-headers 2>/dev/null | wc -l)" "0" "no pods left Pending"
done_or_die
