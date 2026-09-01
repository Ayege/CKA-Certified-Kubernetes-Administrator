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
SC=$(kubectl get sc exam-local -o json 2>/dev/null)
[ -z "$SC" ] && need "StorageClass exam-local not found"
assert_eq "$(echo "$SC" | jq -r '.volumeBindingMode')" "WaitForFirstConsumer" "WaitForFirstConsumer"
assert_eq "$(echo "$SC" | jq -r '.provisioner')" "kubernetes.io/no-provisioner" "no-provisioner"
assert_eq "$(echo "$SC" | jq -r '.metadata.annotations["storageclass.kubernetes.io/is-default-class"] // "false"')" "true" "marked as default StorageClass"
PV=$(kubectl get pv exam-pv -o json 2>/dev/null)
[ -z "$PV" ] && need "PV exam-pv not found"
assert_eq "$(echo "$PV" | jq -r '.spec.capacity.storage')" "2Gi" "PV is 2Gi"
assert_eq "$(echo "$PV" | jq -r '.spec.local.path')" "/mnt/exam-pv" "local path /mnt/exam-pv"
assert_contains "$(echo "$PV" | jq -r '.spec.nodeAffinity.required.nodeSelectorTerms[0].matchExpressions[0].values | join(",")')" "controlplane" "pinned to controlplane"
C=$(kubectl -n data get pvc exam-pvc -o json 2>/dev/null)
[ -z "$C" ] && need "PVC data/exam-pvc not found"
assert_eq "$(echo "$C" | jq -r '.spec.storageClassName')" "exam-local" "PVC picked up the default class"
waitfor 25 sh -c 'kubectl -n data get pvc exam-pvc -o jsonpath="{.status.phase}" | grep -qx Bound'
assert_eq "$(kubectl -n data get pvc exam-pvc -o jsonpath='{.status.phase}' 2>/dev/null)" "Bound" "PVC is Bound"
assert_eq "$(kubectl -n data get pod writer -o jsonpath='{.status.phase}' 2>/dev/null)" "Running" "pod writer is Running"
assert_eq "$(kubectl -n data get pod writer -o jsonpath='{.spec.containers[0].volumeMounts[?(@.mountPath=="/srv")].mountPath}' 2>/dev/null)" "/srv" "mounted at /srv"
done_or_die
