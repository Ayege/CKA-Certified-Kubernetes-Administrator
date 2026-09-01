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
DD=$(kubectl -n data get netpol default-deny-ingress -o json 2>/dev/null)
if [ -z "$DD" ]; then bad "netpol data/default-deny-ingress missing"
else
  assert_eq "$(echo "$DD" | jq -c '.spec.podSelector')" "{}" "default-deny selects all pods in data"
  assert_eq "$(echo "$DD" | jq -r '(.spec.ingress // []) | length')" "0" "default-deny has no ingress rules"
fi
P=$(kubectl -n data get netpol cache-lockdown -o json 2>/dev/null)
[ -z "$P" ] && need "netpol data/cache-lockdown missing"
assert_eq "$(echo "$P" | jq -r '.spec.podSelector.matchLabels.app')" "cache" "targets app=cache only"
assert_eq "$(echo "$P" | jq -r '.spec.ingress[0].from | length')" "1" "exactly one allowed source"
assert_eq "$(echo "$P" | jq -r '.spec.ingress[0].from[0].namespaceSelector.matchLabels.name')" "edge" "source is the edge namespace"
assert_eq "$(echo "$P" | jq -r '.spec.ingress[0].ports[0].port')" "6379" "restricted to port 6379"
assert_eq "$(echo "$P" | jq -r '.spec.ingress[0].ports[0].protocol // "TCP"')" "TCP" "protocol TCP"
[ "$(echo "$P" | jq -r '.spec.ingress[0].from[0].ipBlock // "null"')" != "null" ] && bad "an ipBlock peer widens this beyond the edge namespace"
done_or_die
