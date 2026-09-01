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
assert_eq "$(kubectl -n apps get cm svc-config -o jsonpath='{.data.TIMEOUT}' 2>/dev/null)" "30" "ConfigMap TIMEOUT=30"
assert_eq "$(kubectl -n apps get cm svc-config -o jsonpath='{.data.RETRIES}' 2>/dev/null)" "5"  "ConfigMap RETRIES=5"
assert_eq "$(kubectl -n apps get secret svc-token -o jsonpath='{.data.API_KEY}' 2>/dev/null | base64 -d)" "abc123xyz" "Secret API_KEY correct"
D=$(kubectl -n apps get deploy worker -o json 2>/dev/null)
[ -z "$D" ] && need "deployment apps/worker not found"
assert_eq "$(echo "$D" | jq -r '.spec.replicas')" "2" "2 replicas"
waitfor 40 sh -c 'kubectl -n apps get deploy worker -o jsonpath="{.status.availableReplicas}" | grep -qx 2'
assert_eq "$(kubectl -n apps get deploy worker -o jsonpath='{.status.availableReplicas}' 2>/dev/null)" "2" "both replicas available"
POD=$(kubectl -n apps get pods -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.name|startswith("worker-")) | select(.status.phase=="Running") | .metadata.name][0]')
[ "$POD" = "null" ] || [ -z "$POD" ] && need "no Running worker pod"
E=$(kubectl -n apps exec "$POD" -- env 2>/dev/null)
assert_contains "$E" "TIMEOUT=30"      "TIMEOUT env var present"
assert_contains "$E" "RETRIES=5"       "RETRIES env var present"
assert_contains "$E" "API_KEY=abc123xyz" "API_KEY env var from the Secret"
F=$(kubectl -n apps exec "$POD" -- ls /etc/svc 2>/dev/null)
assert_contains "$F" "TIMEOUT" "ConfigMap mounted as files at /etc/svc"
done_or_die
