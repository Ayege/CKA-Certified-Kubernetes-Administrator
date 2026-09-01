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
C=$(kubectl get cronjob hourly-backup -o json 2>/dev/null)
[ -z "$C" ] && need "CronJob hourly-backup not found"
assert_eq "$(echo "$C" | jq -r '.spec.schedule')" "0 * * * *" "schedule is hourly"
assert_eq "$(echo "$C" | jq -r '.spec.successfulJobsHistoryLimit')" "3" "successfulJobsHistoryLimit=3"
assert_contains "$(echo "$C" | jq -r '.spec.jobTemplate.spec.template.spec.containers[0].image')" "busybox" "busybox image"
M=$(kubectl get jobs -o json 2>/dev/null | jq -c '[.items[] | select(.metadata.name != "cleanup-job") | select((.spec.template.spec.containers[0].image // "") | test("busybox"))][0]')
[ "$M" = "null" ] || [ -z "$M" ] && need "no manually created Job found — use: k create job --from=cronjob/hourly-backup <name>"
NAME=$(echo "$M" | jq -r '.metadata.name')
ok "manual Job '$NAME' exists"
waitfor 40 sh -c "kubectl get job $NAME -o jsonpath='{.status.succeeded}' | grep -qx 1"
assert_eq "$(kubectl get job $NAME -o jsonpath='{.status.succeeded}' 2>/dev/null)" "1" "manual Job completed"
assert_contains "$(kubectl logs job/$NAME --tail=5 2>/dev/null)" "backup-script.sh" "manual Job logged its output"
done_or_die
