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
P=$(kubectl -n frontend get netpol frontend-egress -o json 2>/dev/null)
[ -z "$P" ] && need "netpol frontend/frontend-egress not found"
assert_eq "$(echo "$P" | jq -c '.spec.podSelector')" "{}" "selects all pods in frontend"
assert_contains "$(echo "$P" | jq -r '.spec.policyTypes | join(",")')" "Egress" "policyType Egress"
assert_ge "$(echo "$P" | jq -r '[.spec.egress[] | select((.ports // []) | any(.port == 8080))] | length')" 1 "egress rule for TCP 8080"
assert_contains "$(echo "$P" | jq -r '[.spec.egress[] | select((.ports // []) | any(.port == 8080)) | .to[]?.namespaceSelector.matchLabels.name] | join(",")')" "backend" "8080 egress targets the backend namespace"
assert_ge "$(echo "$P" | jq -r '[.spec.egress[].ports[]? | select(.port == 53 and (.protocol // "TCP") == "UDP")] | length')" 1 "DNS egress on UDP 53"
assert_ge "$(echo "$P" | jq -r '[.spec.egress[].ports[]? | select(.port == 53 and (.protocol // "TCP") == "TCP")] | length')" 1 "DNS egress on TCP 53"
if kubectl -n frontend exec frontend-web -- getent hosts backend-api.backend.svc.cluster.local >/dev/null 2>&1; then
  echo "  [info] live DNS resolution from frontend-web works"
else
  echo "  [info] live DNS lookup failed — if your CNI enforces policy, re-check the port 53 rule"
fi
done_or_die
