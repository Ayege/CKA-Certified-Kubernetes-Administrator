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
PV=$(kubectl get pv my-pv -o json 2>/dev/null)
[ -z "$PV" ] && need "PV my-pv not found"
assert_eq "$(echo "$PV" | jq -r '.spec.capacity.storage')" "1Gi" "capacity 1Gi"
assert_eq "$(echo "$PV" | jq -r '.spec.accessModes[0]')" "ReadWriteOnce" "ReadWriteOnce"
assert_eq "$(echo "$PV" | jq -r '.spec.storageClassName')" "manual" "storageClassName manual"
assert_eq "$(echo "$PV" | jq -r '.spec.persistentVolumeReclaimPolicy')" "Retain" "reclaim policy Retain"
assert_eq "$(echo "$PV" | jq -r '.spec.hostPath.path')" "/data/exercise-12" "hostPath /data/exercise-12"
waitfor 30 sh -c 'kubectl -n exercise-12 get pvc my-pvc -o jsonpath="{.status.phase}" | grep -qx Bound'
assert_eq "$(kubectl -n exercise-12 get pvc my-pvc -o jsonpath='{.status.phase}' 2>/dev/null)" "Bound" "PVC is Bound"
assert_eq "$(kubectl -n exercise-12 get pvc my-pvc -o jsonpath='{.spec.resources.requests.storage}' 2>/dev/null)" "500Mi" "PVC requests 500Mi"
waitfor 30 sh -c 'kubectl -n exercise-12 get pod storage-consumer -o jsonpath="{.status.phase}" | grep -qx Running'
assert_eq "$(kubectl -n exercise-12 get pod storage-consumer -o jsonpath='{.status.phase}' 2>/dev/null)" "Running" "pod is Running, not Pending"
assert_cmd "a file was written into the volume" sh -c "kubectl -n exercise-12 exec storage-consumer -- ls /data | grep -q ."
done_or_die
