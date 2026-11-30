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
SC=$(kubectl get sc local-storage -o json 2>/dev/null)
[ -z "$SC" ] && need "StorageClass local-storage not found"
assert_eq "$(echo "$SC" | jq -r '.provisioner')" "kubernetes.io/no-provisioner" "provisioner is no-provisioner"
assert_eq "$(echo "$SC" | jq -r '.volumeBindingMode')" "WaitForFirstConsumer" "volumeBindingMode WaitForFirstConsumer"
PV=$(kubectl get pv local-pv-1 -o json 2>/dev/null)
[ -z "$PV" ] && need "PV local-pv-1 not found"
assert_eq "$(echo "$PV" | jq -r '.spec.capacity.storage')" "1Gi" "capacity 1Gi"
assert_eq "$(echo "$PV" | jq -r '.spec.accessModes[0]')" "ReadWriteOnce" "ReadWriteOnce"
assert_eq "$(echo "$PV" | jq -r '.spec.storageClassName')" "local-storage" "storageClassName local-storage"
assert_eq "$(echo "$PV" | jq -r '.spec.local.path')" "/mnt/k8s-pv" "local path /mnt/k8s-pv"
NODE=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
assert_contains "$(echo "$PV" | jq -r '.spec.nodeAffinity.required.nodeSelectorTerms[0].matchExpressions[0].values | join(",")')" "$NODE" "nodeAffinity pins the PV to $NODE"
assert_eq "$(echo "$PV" | jq -r '.status.phase')" "Available" "PV is Available, nothing bound yet"
done_or_die
