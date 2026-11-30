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
P=$(kubectl -n exercise-05 get netpol backend-policy -o json 2>/dev/null)
[ -z "$P" ] && need "NetworkPolicy exercise-05/backend-policy not found"
assert_eq "$(echo "$P" | jq -r '.spec.podSelector.matchLabels.role')" "backend" "selects role=backend"
assert_contains "$(echo "$P" | jq -r '.spec.policyTypes | join(",")')" "Ingress" "policyTypes includes Ingress"
assert_eq "$(echo "$P" | jq -r '.spec.ingress[0].from | length')" "1" "exactly one allowed source"
assert_eq "$(echo "$P" | jq -r '.spec.ingress[0].from[0].podSelector.matchLabels.role')" "frontend" "source is role=frontend"
assert_eq "$(echo "$P" | jq -r '.spec.ingress[0].ports[0].port')" "80" "restricted to port 80"
assert_eq "$(echo "$P" | jq -r '.spec.ingress[0].ports[0].protocol // "TCP"')" "TCP" "protocol TCP"
assert_contains "$(echo "$P" | jq -r '.spec.policyTypes | join(",")')" "Egress" "policyTypes includes Egress"
D=$(echo "$P" | jq -r '[.spec.egress[]?.ports[]? | select(.port==53)] | length')
assert_ge "$D" 1 "DNS egress on port 53 allowed"
if kubectl -n exercise-05 exec frontend -- getent hosts backend >/dev/null 2>&1; then
  echo "  [info] DNS still resolves from frontend"
else
  echo "  [info] DNS lookup failed — if your CNI enforces policy, re-check the port 53 rule"
fi
done_or_die
