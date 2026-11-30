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
kubectl get ns exercise-17 >/dev/null 2>&1 || need "namespace exercise-17 missing"
P=$(kubectl -n exercise-17 get pod broken-app -o json 2>/dev/null)
[ -z "$P" ] && need "pod exercise-17/broken-app not found"
assert_contains "$(echo "$P" | jq -r '.spec.containers[0].image')" "nginx:1.27" "broken-app runs nginx:1.27"
assert_eq "$(echo "$P" | jq -r '.status.phase')" "Running" "pod is Running"
N=$(echo "$P" | jq -r '(.spec.ephemeralContainers // []) | length')
assert_ge "$N" 1 "an ephemeral debug container was attached"
[ "${N:-0}" -eq 0 ] && done_or_die
assert_contains "$(echo "$P" | jq -r '[.spec.ephemeralContainers[].image] | join(",")')" "busybox" "debug container uses busybox"
TG=$(echo "$P" | jq -r '[.spec.ephemeralContainers[].targetContainerName // empty] | join(",")')
assert_contains "$TG" "broken-app" "--target=broken-app was used (shares the process namespace)"
done_or_die
