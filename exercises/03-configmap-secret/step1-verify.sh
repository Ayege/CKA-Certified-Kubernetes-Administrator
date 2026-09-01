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
kubectl get ns exercise-03 >/dev/null 2>&1 || need "namespace exercise-03 missing"
C=$(kubectl -n exercise-03 get cm app-config -o json 2>/dev/null)
[ -z "$C" ] && need "ConfigMap app-config not found"
assert_eq "$(echo "$C" | jq -r '.data.APP_MODE')"  "production" "APP_MODE=production"
assert_eq "$(echo "$C" | jq -r '.data.LOG_LEVEL')" "debug"      "LOG_LEVEL=debug"
S=$(kubectl -n exercise-03 get secret db-creds -o json 2>/dev/null)
[ -z "$S" ] && need "Secret db-creds not found"
assert_eq "$(echo "$S" | jq -r '.data.DB_USER' | base64 -d 2>/dev/null)" "admin"      "DB_USER=admin"
assert_eq "$(echo "$S" | jq -r '.data.DB_PASS' | base64 -d 2>/dev/null)" 's3cretP@ss' "DB_PASS correct"
done_or_die
