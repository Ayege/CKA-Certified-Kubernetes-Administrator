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
if kubectl -n exercise-20 get pod bad-pod >/dev/null 2>&1; then
  bad "bad-pod exists in exercise-20 — enforce=restricted should have rejected it. Check the label."
else
  ok "no privileged pod in exercise-20 (enforce rejected it)"
fi
R=$(kubectl -n exercise-20 run probe-priv --image=nginx:1.27 --dry-run=server \
      --overrides='{"spec":{"containers":[{"name":"probe-priv","image":"nginx:1.27","securityContext":{"privileged":true}}]}}' 2>&1)
case "$R" in
  *violate*|*forbidden*|*Forbidden*) ok "API server actively rejects privileged pods in exercise-20" ;;
  *) bad "a privileged pod was NOT rejected in exercise-20 — enforce label is not working" ;;
esac
waitfor 25 sh -c 'kubectl -n exercise-20-baseline get pod good-pod -o jsonpath="{.status.phase}" | grep -qx Running'
assert_eq "$(kubectl -n exercise-20-baseline get pod good-pod -o jsonpath='{.status.phase}' 2>/dev/null)" "Running" "good-pod is Running under baseline"
assert_eq "$(kubectl -n exercise-20-baseline get pod good-pod -o jsonpath='{.spec.securityContext.runAsNonRoot}' 2>/dev/null)" "true" "good-pod sets runAsNonRoot"
waitfor 25 sh -c 'kubectl -n exercise-20-audit get pod audit-pod -o jsonpath="{.status.phase}" | grep -qx Running'
A=$(kubectl -n exercise-20-audit get pod audit-pod -o json 2>/dev/null)
[ -z "$A" ] && bad "audit-pod not found in exercise-20-audit — audit mode should have allowed it" || {
  assert_eq "$(echo "$A" | jq -r '.status.phase')" "Running" "audit-pod is Running (audit never blocks)"
  assert_eq "$(echo "$A" | jq -r '.spec.containers[0].securityContext.privileged // false')" "true" "audit-pod really is privileged"; }
done_or_die
