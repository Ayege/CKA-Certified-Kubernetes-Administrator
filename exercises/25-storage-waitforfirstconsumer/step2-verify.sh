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
C=$(kubectl -n exercise-25 get pvc local-pvc -o json 2>/dev/null)
[ -z "$C" ] && need "PVC exercise-25/local-pvc not found"
assert_eq "$(echo "$C" | jq -r '.spec.storageClassName')" "local-storage" "storageClassName local-storage"
assert_eq "$(echo "$C" | jq -r '.spec.resources.requests.storage')" "1Gi" "requests 1Gi"
assert_eq "$(echo "$C" | jq -r '.spec.accessModes[0]')" "ReadWriteOnce" "ReadWriteOnce"
PH=$(echo "$C" | jq -r '.status.phase')
[ "$PH" = "Pending" ] && ok "PVC is Pending — deferred binding working as designed" \
  || bad "PVC is '$PH', expected Pending. Did you create the consumer pod early? Delete it and re-check."
done_or_die
