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
waitfor 30 sh -c 'kubectl -n exercise-25 get pod app-pod -o jsonpath="{.status.phase}" | grep -qx Running'
P=$(kubectl -n exercise-25 get pod app-pod -o json 2>/dev/null)
[ -z "$P" ] && need "pod exercise-25/app-pod not found"
assert_eq "$(echo "$P" | jq -r '.status.phase')" "Running" "app-pod is Running"
assert_eq "$(echo "$P" | jq -r '.spec.volumes[0].persistentVolumeClaim.claimName')" "local-pvc" "pod references local-pvc"
assert_eq "$(echo "$P" | jq -r '[.spec.containers[0].volumeMounts[] | select(.mountPath=="/data")] | length')" "1" "mounted at /data"
assert_eq "$(kubectl -n exercise-25 get pvc local-pvc -o jsonpath='{.status.phase}' 2>/dev/null)" "Bound" "PVC is now Bound"
assert_eq "$(kubectl get pv local-pv-1 -o jsonpath='{.status.phase}' 2>/dev/null)" "Bound" "PV is Bound"
assert_eq "$(kubectl get pv local-pv-1 -o jsonpath='{.spec.claimRef.name}' 2>/dev/null)" "local-pvc" "PV claimed by local-pvc"
assert_eq "$(kubectl -n exercise-25 exec app-pod -- cat /data/test.txt 2>/dev/null | tr -d '\r\n')" "hello" "wrote and read back /data/test.txt"
done_or_die
