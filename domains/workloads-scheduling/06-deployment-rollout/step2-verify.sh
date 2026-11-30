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
D=$(kubectl -n exercise-06 get deploy web -o json 2>/dev/null)
[ -z "$D" ] && need "deployment web not found"
IMG=$(echo "$D" | jq -r '.spec.template.spec.containers[0].image')
assert_contains "$IMG" "nginx:1.27" "image is back on nginx:1.27"
case "$IMG" in *9.9.9*) bad "still pointing at the broken image" ;; esac
assert_eq "$(echo "$D" | jq -r '.status.availableReplicas // 0')" "3" "3 replicas available"
assert_eq "$(echo "$D" | jq -r '.status.unavailableReplicas // 0')" "0" "0 replicas unavailable"
assert_eq "$(kubectl -n exercise-06 get pods -o json | jq -r '[.items[].spec.containers[0].image] | map(select(test("9.9.9"))) | length')" "0" "no pod runs the broken image"
assert_ge "$(kubectl -n exercise-06 rollout history deploy/web 2>/dev/null | grep -c '^[0-9]')" 3 "history shows the bad rollout and the rollback"
done_or_die
