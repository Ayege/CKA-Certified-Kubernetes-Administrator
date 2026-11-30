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
V=$(kubectl get pod vip -o json 2>/dev/null)
[ -z "$V" ] && need "pod 'vip' not found"
assert_eq "$(echo "$V" | jq -r '.spec.priorityClassName')" "high-priority" "vip uses high-priority"
assert_ne "$(echo "$V" | jq -r '.spec.containers[0].resources.requests.memory // "none"')" "none" "vip has a memory request"
waitfor 45 sh -c 'kubectl get pod vip -o jsonpath="{.status.phase}" | grep -qx Running'
assert_eq "$(kubectl get pod vip -o jsonpath='{.status.phase}' 2>/dev/null)" "Running" "vip is Running"
HP=$(kubectl get pod hog -o jsonpath='{.status.phase}' 2>/dev/null)
if [ -z "$HP" ]; then
  ok "hog was preempted and removed to make room for vip"
elif [ "$HP" = "Pending" ]; then
  ok "hog is Pending — it lost its slot to the higher-priority pod"
else
  bad "hog is still $HP — no preemption happened. Make both requests large enough that only one fits."
fi
E=$(kubectl get events --sort-by=.lastTimestamp 2>/dev/null | grep -ci preempt)
[ "${E:-0}" -ge 1 ] && ok "preemption events recorded" || echo "  [info] no preempt event visible (events expire after ~1h)"
done_or_die
