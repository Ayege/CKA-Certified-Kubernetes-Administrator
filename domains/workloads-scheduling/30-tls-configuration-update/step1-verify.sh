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
C=$(kubectl -n exercise-30 get cm nginx-tls-conf -o json 2>/dev/null)
[ -z "$C" ] && need "ConfigMap exercise-30/nginx-tls-conf not found"
CONF=$(echo "$C" | jq -r '.data["default.conf"] // ""')
PROTO=$(echo "$CONF" | grep -o 'ssl_protocols[^;]*' | head -1)
echo "  ssl_protocols line: ${PROTO:-<not found>}"
assert_contains "$PROTO" "TLSv1.2" "TLSv1.2 enabled"
assert_contains "$PROTO" "TLSv1.3" "TLSv1.3 still enabled"
case "$PROTO" in *TLSv1.1*|*SSLv3*) bad "an obsolete protocol was enabled — only 1.2 and 1.3 were asked for" ;; esac
D=$(kubectl -n exercise-30 get deploy secure-app -o json 2>/dev/null)
[ -z "$D" ] && need "deployment exercise-30/secure-app not found"
GEN=$(echo "$D" | jq -r '.metadata.generation')
[ "${GEN:-1}" -gt 1 ] && ok "deployment was rolled (generation $GEN) so pods reloaded the config" \
  || bad "deployment has never been rolled — a mounted ConfigMap change alone does not restart nginx"
waitfor 45 sh -c 'kubectl -n exercise-30 get deploy secure-app -o jsonpath="{.status.availableReplicas}" | grep -qE "^[1-9]"'
assert_ge "$(kubectl -n exercise-30 get deploy secure-app -o jsonpath='{.status.availableReplicas}' 2>/dev/null)" 1 "deployment is available"
POD=$(kubectl -n exercise-30 get pods -l app=secure-app -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
[ -n "$POD" ] && {
  LIVE=$(kubectl -n exercise-30 exec "$POD" -- grep -o 'ssl_protocols[^;]*' /etc/nginx/conf.d/default.conf 2>/dev/null)
  assert_contains "$LIVE" "TLSv1.2" "the running pod has the updated file mounted"; }
done_or_die
