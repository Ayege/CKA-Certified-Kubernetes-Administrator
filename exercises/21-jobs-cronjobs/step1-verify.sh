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
J=$(kubectl get job cleanup-job -o json 2>/dev/null)
[ -z "$J" ] && need "Job cleanup-job not found in the default namespace"
assert_eq "$(echo "$J" | jq -r '.spec.completions')" "3" "completions=3"
assert_eq "$(echo "$J" | jq -r '.spec.parallelism')" "1" "parallelism=1 (serial)"
assert_contains "$(echo "$J" | jq -r '.spec.template.spec.containers[0].image')" "busybox" "busybox image"
waitfor 40 sh -c 'kubectl get job cleanup-job -o jsonpath="{.status.succeeded}" | grep -qx 3'
assert_eq "$(kubectl get job cleanup-job -o jsonpath='{.status.succeeded}' 2>/dev/null)" "3" "3 successful completions"
P=$(kubectl get pods -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.labels["job-name"]=="cleanup-job")] | length')
assert_ge "$P" 3 "three pods were created"
L=$(kubectl logs job/cleanup-job --tail=5 2>/dev/null)
assert_contains "$L" "Cleanup complete" "job pods logged the expected output"
done_or_die
