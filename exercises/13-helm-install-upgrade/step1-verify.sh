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
command -v helm >/dev/null 2>&1 || need "helm is not installed yet — wait for setup to finish and retry"
kubectl get ns exercise-13 >/dev/null 2>&1 || need "namespace exercise-13 missing"
H=$(helm list -n exercise-13 -o json 2>/dev/null)
[ "$(echo "$H" | jq -r '[.[] | select(.name=="web")] | length')" = "1" ] \
  && ok "helm release 'web' exists in exercise-13" || need "no helm release named 'web' in exercise-13"
assert_eq "$(echo "$H" | jq -r '.[] | select(.name=="web") | .status')" "deployed" "release status is deployed"
REV=$(echo "$H" | jq -r '.[] | select(.name=="web") | .revision')
assert_ge "$REV" 2 "release is at revision 2 or later (install + upgrade)"
assert_eq "$(helm get values web -n exercise-13 -o json 2>/dev/null | jq -r '.replicaCount')" "3" "current values have replicaCount=3"
assert_ge "$(helm history web -n exercise-13 -o json 2>/dev/null | jq -r 'length')" 2 "history shows 2+ revisions"
waitfor 45 sh -c 'kubectl -n exercise-13 get deploy -o json | jq -e "[.items[].status.availableReplicas] | add == 3" >/dev/null'
assert_eq "$(kubectl -n exercise-13 get deploy -o json 2>/dev/null | jq -r '[.items[].status.availableReplicas // 0] | add')" "3" "3 pods available after the upgrade"
done_or_die
