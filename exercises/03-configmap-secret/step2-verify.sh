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
waitfor 25 sh -c 'kubectl -n exercise-03 get pod app -o jsonpath="{.status.phase}" | grep -q Running'
kubectl -n exercise-03 get pod app >/dev/null 2>&1 || need "pod exercise-03/app not found"
E=$(kubectl -n exercise-03 exec app -- env 2>/dev/null)
[ -z "$E" ] && need "could not exec into the pod — is it Running?"
assert_contains "$E" "APP_MODE=production" "APP_MODE env var"
assert_contains "$E" "LOG_LEVEL=debug"     "LOG_LEVEL env var"
assert_contains "$E" "DB_USER=admin"       "DB_USER env var from Secret"
assert_contains "$E" 'DB_PASS=s3cretP@ss'  "DB_PASS env var from Secret"
F=$(kubectl -n exercise-03 exec app -- ls /etc/config 2>/dev/null)
assert_contains "$F" "APP_MODE"  "/etc/config/APP_MODE exists"
assert_contains "$F" "LOG_LEVEL" "/etc/config/LOG_LEVEL exists"
V=$(kubectl -n exercise-03 exec app -- cat /etc/config/APP_MODE 2>/dev/null | tr -d '\r\n')
assert_eq "$V" "production" "mounted file contains the right value"
done_or_die
