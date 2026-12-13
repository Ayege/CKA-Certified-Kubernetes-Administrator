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
AS="--as=system:serviceaccount:exercise-04:dev-sa"
assert_eq "$(kubectl auth can-i list deployments -n exercise-04 $AS 2>/dev/null)" "yes" "can list deployments"
assert_eq "$(kubectl auth can-i patch deployments --subresource=scale -n exercise-04 $AS 2>/dev/null)" "yes" "can patch deployments/scale"
assert_eq "$(kubectl auth can-i update deployments --subresource=scale -n exercise-04 $AS 2>/dev/null)" "yes" "can update deployments/scale"
assert_eq "$(kubectl auth can-i delete deployments -n exercise-04 $AS 2>/dev/null)" "no" "cannot delete deployments"
assert_eq "$(kubectl auth can-i list pods -n exercise-04 $AS 2>/dev/null)" "yes" "original pod rule intact"
done_or_die
