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
assert_eq "$(kubectl get ns locked -o jsonpath='{.metadata.labels.pod-security\.kubernetes\.io/enforce}' 2>/dev/null)" "restricted" "namespace locked enforces restricted"
J=$(kubectl -n locked get job compliant-job -o json 2>/dev/null)
[ -z "$J" ] && need "Job locked/compliant-job not found"
waitfor 40 sh -c 'kubectl -n locked get job compliant-job -o jsonpath="{.status.succeeded}" | grep -qE "^[1-9]"'
assert_ge "$(kubectl -n locked get job compliant-job -o jsonpath='{.status.succeeded}' 2>/dev/null)" 1 "Job completed successfully"
S=$(echo "$J" | jq -r '.spec.template.spec')
C=$(echo "$J" | jq -r '.spec.template.spec.containers[0].securityContext // {}')
NR=$(echo "$S" | jq -r '.securityContext.runAsNonRoot // empty'); [ -z "$NR" ] && NR=$(echo "$C" | jq -r '.runAsNonRoot // "false"')
assert_eq "$NR" "true" "runAsNonRoot: true"
assert_eq "$(echo "$C" | jq -r '.allowPrivilegeEscalation // "true"')" "false" "allowPrivilegeEscalation: false"
assert_contains "$(echo "$C" | jq -r '(.capabilities.drop // []) | join(",")')" "ALL" "capabilities dropped: ALL"
SP=$(echo "$S" | jq -r '.securityContext.seccompProfile.type // empty'); [ -z "$SP" ] && SP=$(echo "$C" | jq -r '.seccompProfile.type // "none"')
assert_eq "$SP" "RuntimeDefault" "seccompProfile RuntimeDefault"
done_or_die
