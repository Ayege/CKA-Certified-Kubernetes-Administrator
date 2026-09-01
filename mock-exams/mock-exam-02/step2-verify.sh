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
D=$(kubectl -n apps get deploy api -o json 2>/dev/null)
[ -z "$D" ] && need "deployment apps/api not found"
assert_eq "$(echo "$D" | jq -r '.spec.strategy.rollingUpdate.maxUnavailable')" "1" "maxUnavailable=1"
assert_eq "$(echo "$D" | jq -r '.spec.strategy.rollingUpdate.maxSurge')" "1" "maxSurge=1"
IMG=$(echo "$D" | jq -r '.spec.template.spec.containers[0].image')
echo "  current image: $IMG"
assert_contains "$IMG" "nginx:1.27" "final image is nginx:1.27"
case "$IMG" in *1.28*) bad "still on 1.28 — you have not rolled back" ;; esac
assert_ge "$(kubectl -n apps rollout history deploy/api 2>/dev/null | grep -c '^[0-9]')" 3 "history shows both rollouts and the rollback"
waitfor 40 sh -c 'kubectl -n apps get deploy api -o jsonpath="{.status.availableReplicas}" | grep -qx 4'
assert_eq "$(kubectl -n apps get deploy api -o jsonpath='{.status.availableReplicas}' 2>/dev/null)" "4" "4 replicas available"
assert_eq "$(kubectl -n apps get deploy api -o jsonpath='{.status.unavailableReplicas}' 2>/dev/null)" "" "0 replicas unavailable"
assert_eq "$(kubectl -n apps get pods -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.name|startswith("api-")) | select(.spec.containers[0].image | test("1.28|1.25"))] | length')" "0" "no pod is running an old image"
done_or_die
