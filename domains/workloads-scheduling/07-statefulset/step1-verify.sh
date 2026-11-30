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
S=$(kubectl -n exercise-07 get svc mysql -o json 2>/dev/null)
[ -z "$S" ] && need "Service exercise-07/mysql not found"
assert_eq "$(echo "$S" | jq -r '.spec.clusterIP')" "None" "service is headless (clusterIP None)"
waitfor 60 sh -c 'kubectl -n exercise-07 get sts mysql -o jsonpath="{.status.readyReplicas}" | grep -qx 3'
T=$(kubectl -n exercise-07 get sts mysql -o json 2>/dev/null)
[ -z "$T" ] && need "StatefulSet exercise-07/mysql not found"
assert_eq "$(echo "$T" | jq -r '.spec.serviceName')" "mysql" "serviceName points at the headless service"
assert_eq "$(echo "$T" | jq -r '.spec.replicas')" "3" "3 replicas requested"
assert_eq "$(echo "$T" | jq -r '.status.readyReplicas // 0')" "3" "3 replicas ready"
assert_eq "$(echo "$T" | jq -r '.spec.volumeClaimTemplates[0].metadata.name')" "data" "volumeClaimTemplate named data"
for i in 0 1 2; do assert_cmd "pod mysql-$i exists with its stable name" kubectl -n exercise-07 get pod mysql-$i; done
assert_eq "$(kubectl -n exercise-07 get pvc -o json | jq -r '[.items[] | select(.metadata.name | startswith("data-mysql-")) | select(.status.phase=="Bound")] | length')" "3" "3 PVCs bound, one per replica"
done_or_die
